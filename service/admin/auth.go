package admin

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"os"
	"strconv"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	permission "github.com/nyan233/airim/infra/service/permission/client"
	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/infra/session"
	"github.com/nyan233/airim/service/admin/client/model"
	"github.com/nyan233/airim/service/admin/client/pb"
	"golang.org/x/crypto/bcrypt"
	"google.golang.org/protobuf/proto"
)

const sessionTTL = 24 * time.Hour
const tokenPrefix = "adm_"

func (s *Server) bootstrap(ctx context.Context) error {
	current, err := db.First[model.Account](ctx, s.db, eq("account", rootAccount))
	if err != nil || current != nil {
		return err
	}
	password := os.Getenv("AIRIM_ADMIN_BOOTSTRAP_PASSWORD")
	if password == "" {
		password = initialPassword
	} else if !validNewPassword(password) {
		return fmt.Errorf("AIRIM_ADMIN_BOOTSTRAP_PASSWORD must contain 12 to 72 bytes")
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
	if err != nil {
		return err
	}
	return s.db.Transact(ctx, false, func(tx *db.Tx) error {
		existing, err := db.First[model.Account](ctx, tx, eq("account", rootAccount))
		if err != nil || existing != nil {
			return err
		}
		_, err = tx.Insert(ctx, &model.Account{Account: rootAccount, PasswordHash: string(hash), MustChangePassword: true, AuthVersion: 1},
			"account", "password_hash", "must_change_password", "disabled", "auth_version")
		return err
	})
}

func validNewPassword(password string) bool {
	return len(password) >= 12 && len(password) <= 72 && strings.TrimSpace(password) != ""
}

func accountView(row *model.Account) *pb.Account {
	return &pb.Account{Id: row.Id, Account: row.Account, Root: row.Account == rootAccount, Disabled: row.Disabled, MustChangePassword: row.MustChangePassword}
}

func unauthenticated() error {
	return reject(pb.ErrorCode_ADMIN_UNAUTHENTICATED, "invalid administrator credentials or session")
}

func (s *Server) newToken(ctx context.Context, account *model.Account, version, expires int64) (string, error) {
	accountID := account.Id
	role := permission.RoleSuperadmin
	if account.Account != rootAccount {
		binding, err := s.permissions.GetSubject(ctx, &permissionpb.GetSubjectRequest{Key: subjectKey(accountID)})
		if err != nil {
			return "", err
		}
		role = binding.GetSubject().GetRoleId()
	}
	data, err := proto.Marshal(&pb.ModelSession{AccountId: accountID, AccountVersion: version})
	if err != nil {
		return "", err
	}
	id, err := session.SetUntil(ctx, s.sessions, &session.Session{
		Type: "admin", Key: strconv.FormatInt(accountID, 10), RbacKey: subjectKey(accountID), Role: role, AccountVersion: version, Data: data,
	}, expires)
	if err != nil {
		return "", err
	}
	return tokenPrefix + id, nil
}

func tokenHash(token string) string {
	raw, ok := strings.CutPrefix(token, tokenPrefix)
	if !ok || !session.ValidID(raw) {
		return ""
	}
	sum := sha256.Sum256([]byte(raw))
	return hex.EncodeToString(sum[:])
}

// A gateway assertion and a direct token must resolve to the same durable
// session. A logout can have committed since the gateway checked Valkey.
func adminSession(ctx context.Context, from db.Selector, token string) (*model.Session, error) {
	actor, signed := rpc.IdentityFromContext(ctx)
	var hash string
	if signed {
		if actor.Type != "admin" || actor.AccountVersion <= 0 || !session.ValidHash(actor.SessionHash) {
			return nil, unauthenticated()
		}
		hash = actor.SessionHash
	} else {
		if rpc.HeadersFromContext(ctx).FromService == "gateway" {
			return nil, unauthenticated()
		}
		hash = tokenHash(token)
		if hash == "" {
			return nil, nil
		}
	}
	record, err := db.First[model.Session](ctx, from, eq("token_hash", hash))
	if err != nil || record == nil {
		return nil, err
	}
	if signed && (actor.Key != strconv.FormatInt(record.AccountId, 10) ||
		actor.RBACKey != subjectKey(record.AccountId) || actor.AccountVersion != record.AccountVersion) {
		return nil, unauthenticated()
	}
	return record, nil
}

func activeAccount(ctx context.Context, tx *db.Tx, token string, now int64) (*model.Account, error) {
	record, err := adminSession(ctx, tx, token)
	if err != nil {
		return nil, err
	}
	if record == nil || record.AccountId <= 0 || record.AccountVersion <= 0 || record.ExpiresAt <= now {
		return nil, unauthenticated()
	}
	account, err := db.First[model.Account](ctx, tx, eq("id", record.AccountId))
	if err != nil {
		return nil, err
	}
	if account == nil || account.Disabled || account.AuthVersion != record.AccountVersion {
		return nil, unauthenticated()
	}
	return account, nil
}

func issueSession(ctx context.Context, tx *db.Tx, account *model.Account, token string, expires int64) (*pb.SessionResponse, error) {
	_, err := tx.Insert(ctx, &model.Session{TokenHash: tokenHash(token), AccountId: account.Id, ExpiresAt: expires, AccountVersion: account.AuthVersion})
	if err != nil {
		return nil, err
	}
	return &pb.SessionResponse{SessionToken: token, ExpiresAt: expires, Account: accountView(account)}, nil
}

func (s *Server) revokeSessions(ctx context.Context, tx *db.Tx, accountID int64) error {
	var records []model.Session
	if err := tx.Select(ctx, &records, db.Query{Columns: []string{"token_hash"}, Where: []db.Where{eq("account_id", accountID)}}); err != nil {
		return err
	}
	for _, record := range records {
		if err := session.RevokeHash(ctx, s.sessions, record.TokenHash); err != nil {
			return err
		}
	}
	_, err := tx.Delete(ctx, &model.Session{}, eq("account_id", accountID))
	return err
}

func (s *Server) Login(ctx context.Context, req *pb.LoginRequest) (*pb.SessionResponse, error) {
	name := accountName(req.GetAccount())
	password := req.GetPassword()
	if !accountPattern.MatchString(name) || len(password) == 0 || len(password) > 72 {
		return nil, unauthenticated()
	}
	account, err := db.First[model.Account](ctx, s.db, eq("account", name))
	if err != nil {
		return nil, err
	}
	if account == nil || account.Disabled || bcrypt.CompareHashAndPassword([]byte(account.PasswordHash), []byte(password)) != nil {
		return nil, unauthenticated()
	}
	expires := time.Now().Add(sessionTTL).Unix()
	token, err := s.newToken(ctx, account, account.AuthVersion, expires)
	if err != nil {
		return nil, err
	}
	var out *pb.SessionResponse
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		current, err := db.First[model.Account](ctx, tx, eq("id", account.Id))
		if err != nil {
			return err
		}
		if current == nil || current.Disabled || current.AuthVersion != account.AuthVersion {
			return unauthenticated()
		}
		now := time.Now()
		if _, err := tx.Delete(ctx, &model.Session{}, eq("account_id", account.Id),
			db.Where{Column: "expires_at", Comparison: db.LessOrEqual, Value: now.Unix()}); err != nil {
			return err
		}
		out, err = issueSession(ctx, tx, current, token, expires)
		return err
	})
	if err != nil {
		_ = session.RevokeHash(context.WithoutCancel(ctx), s.sessions, tokenHash(token))
		return nil, err
	}
	return out, nil
}

func (s *Server) ChangePassword(ctx context.Context, req *pb.ChangePasswordRequest) (*pb.SessionResponse, error) {
	account, err := s.authenticate(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	password := req.GetNewPassword()
	if !validNewPassword(password) || password == req.GetCurrentPassword() {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "new password must be different and contain 12 to 72 bytes")
	}
	if bcrypt.CompareHashAndPassword([]byte(account.PasswordHash), []byte(req.GetCurrentPassword())) != nil {
		return nil, unauthenticated()
	}
	newHash, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
	if err != nil {
		return nil, err
	}
	expires := time.Now().Add(sessionTTL).Unix()
	token, err := s.newToken(ctx, account, account.AuthVersion+1, expires)
	if err != nil {
		return nil, err
	}
	var out *pb.SessionResponse
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		now := time.Now()
		current, err := activeAccount(ctx, tx, req.SessionToken, now.Unix())
		if err != nil {
			return err
		}
		if current.AuthVersion != account.AuthVersion {
			return unauthenticated()
		}
		current.AuthVersion++
		current.MustChangePassword = false
		if _, err := tx.Update(ctx, current, db.Set{"password_hash": string(newHash), "auth_version": current.AuthVersion,
			"must_change_password": false}, eq("id", current.Id)); err != nil {
			return err
		}
		if err := s.revokeSessions(ctx, tx, current.Id); err != nil {
			return err
		}
		out, err = issueSession(ctx, tx, current, token, expires)
		return err
	})
	if err != nil {
		_ = session.RevokeHash(context.WithoutCancel(ctx), s.sessions, tokenHash(token))
		return nil, err
	}
	return out, nil
}

func (s *Server) Logout(ctx context.Context, req *pb.SessionRequest) (*pb.EmptyResponse, error) {
	record, err := adminSession(ctx, s.db, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if record != nil {
		if err := session.RevokeHash(ctx, s.sessions, record.TokenHash); err != nil {
			return nil, err
		}
		if _, err := s.db.Delete(ctx, &model.Session{}, eq("token_hash", record.TokenHash), eq("account_id", record.AccountId)); err != nil {
			return nil, err
		}
	}
	return &pb.EmptyResponse{}, nil
}

func (s *Server) Me(ctx context.Context, req *pb.SessionRequest) (*pb.AccountResponse, error) {
	account, err := s.authenticate(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	return &pb.AccountResponse{Account: accountView(account)}, nil
}

func (s *Server) authenticate(ctx context.Context, token string) (*model.Account, error) {
	if _, ok := rpc.IdentityFromContext(ctx); !ok && tokenHash(token) == "" {
		return nil, unauthenticated()
	}
	var account *model.Account
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		var err error
		account, err = activeAccount(ctx, tx, token, time.Now().Unix())
		return err
	})
	return account, err
}

func (s *Server) operator(ctx context.Context, token string) (*model.Account, error) {
	account, err := s.authenticate(ctx, token)
	if err != nil {
		return nil, err
	}
	if account.MustChangePassword {
		return nil, reject(pb.ErrorCode_ADMIN_PASSWORD_CHANGE_REQUIRED, "change the temporary password")
	}
	return account, nil
}

// Grant checks use the authenticated account ID, never a caller-supplied subject.
func (s *Server) authorize(ctx context.Context, token, grant string) (*model.Account, error) {
	account, err := s.operator(ctx, token)
	if err != nil {
		return nil, err
	}
	if account.Account == rootAccount {
		return account, nil
	}
	if grant == "" {
		return nil, reject(pb.ErrorCode_ADMIN_FORBIDDEN, "root administrator required")
	}
	if err := s.permissions.Require(ctx, subjectKey(account.Id), grant); err != nil {
		return nil, err
	}
	return account, nil
}

func subjectKey(id int64) string { return fmt.Sprintf("admin:%d", id) }
