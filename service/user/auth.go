package user

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"strconv"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	permission "github.com/nyan233/airim/infra/service/permission/client"
	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/infra/session"
	userclient "github.com/nyan233/airim/service/user/client"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

// Register atomically creates an account and consumes its invitation. Session
// issuance follows the commit. If it fails, the user can log in with the account.
func (s *Server) Register(ctx context.Context, req *pb.RegisterRequest) (*pb.AuthResponse, error) {
	if err := validateDeviceInstance(req.GetDeviceInstanceId()); err != nil {
		return nil, err
	}
	if req.GetDeviceInstanceId() != "" && s.mqttURL == "" {
		return nil, fmt.Errorf("%w: device login requires a configured MQTT URL", ErrInvalidArgument)
	}
	account, err := normalizeAccount(req.GetAccount())
	if err != nil {
		return nil, err
	}
	if err := validatePassword(req.GetPassword()); err != nil {
		return nil, err
	}
	name, err := normalizeName(req.GetName(), account)
	if err != nil {
		return nil, err
	}
	code, err := normalizeInvitationCode(req.GetInvitationCode())
	if err != nil {
		return nil, err
	}
	passwordHash, err := hashPassword(req.GetPassword())
	if err != nil {
		return nil, err
	}
	now := s.now().Unix()
	user := &model.User{
		Account:      account,
		PasswordHash: passwordHash,
		Name:         name,
		CreatedAt:    now,
		UpdatedAt:    now,
	}
	id, err := s.store.InsertUserWithInvitation(ctx, user, code)
	if err != nil {
		return nil, err
	}
	user.Id = id
	return s.issueDeviceSession(ctx, user, now, req.GetDeviceInstanceId())
}

// Login verifies the password and creates a new session.
func (s *Server) Login(ctx context.Context, req *pb.LoginRequest) (_ *pb.AuthResponse, resultErr error) {
	if err := validateDeviceInstance(req.GetDeviceInstanceId()); err != nil {
		return nil, err
	}
	defer func() {
		if errors.Is(resultErr, errInvalidCredentials) {
			s.loginRejected.Add(1)
		}
	}()
	account, err := normalizeAccount(req.GetAccount())
	if err != nil {
		return nil, errInvalidCredentials
	}
	if req.GetPassword() == "" {
		return nil, errInvalidCredentials
	}
	user, err := s.store.UserByAccount(ctx, account)
	if errors.Is(err, ErrNotFound) {
		return nil, errInvalidCredentials
	}
	if err != nil {
		return nil, fmt.Errorf("look up account: %w", err)
	}
	if !verifyPassword(user.PasswordHash, req.GetPassword()) {
		return nil, errInvalidCredentials
	}
	if s.orm != nil {
		if err := requireActiveAccount(ctx, s.orm, user.Id); err != nil {
			return nil, err
		}
	}
	return s.issueDeviceSession(ctx, user, s.now().Unix(), req.GetDeviceInstanceId())
}

// Only lifecycle operations need the session digest. An identity for a
// different domain must not fall back to a token supplied in the request.
func sessionDigest(ctx context.Context, token string) string {
	if actor, ok := rpc.IdentityFromContext(ctx); ok {
		if _, valid := userclient.UserID(actor); valid {
			return actor.SessionHash
		}
		return ""
	}
	if token = strings.TrimSpace(token); token == "" || rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return ""
	}
	return hashSessionToken(token)
}

// Logout is idempotent. Invalidate access before removing the durable record.
func (s *Server) Logout(ctx context.Context, req *pb.LogoutRequest) (*pb.LogoutResponse, error) {
	digest := sessionDigest(ctx, req.GetSessionToken())
	if digest == "" {
		return &pb.LogoutResponse{}, nil
	}
	if err := s.revokeSession(ctx, digest); err != nil {
		return nil, err
	}
	if s.orm != nil {
		var uid int64
		var device string
		err := s.orm.Transact(ctx, false, func(tx *db.Tx) error {
			row, err := db.First[model.Session](ctx, tx, equals("token_hash", digest))
			if row == nil || err != nil {
				return err
			}
			uid = row.UserId
			device, err = inspectBinding(ctx, tx, digest)
			if err != nil {
				return err
			}
			if device != "" {
				if _, err = tx.Delete(ctx, &model.PushEndpoint{}, equals("device_id", device), equals("user_id", uid)); err != nil {
					return err
				}
			}
			return removeSession(ctx, tx, digest)
		})
		if err == nil && device != "" {
			s.disconnectInactive(uid, device)
		}
		return &pb.LogoutResponse{}, err
	}
	if err := s.store.DeleteSession(ctx, digest); err != nil {
		return nil, fmt.Errorf("delete session: %w", err)
	}
	return &pb.LogoutResponse{}, nil
}

func (s *Server) issueSession(ctx context.Context, user *model.User, now int64) (*pb.AuthResponse, error) {
	token, expiresAt, err := s.createSession(ctx, user.Id, now)
	if err != nil {
		return nil, fmt.Errorf("create session: %w", err)
	}
	s.sessionsIssued.Add(1)
	return &pb.AuthResponse{
		ContactIssuer: s.contactIssuer,
		SessionToken:  token,
		ExpiresAt:     expiresAt,
		Profile:       s.toProfile(user),
	}, nil
}

// Issue once, outside retried database writes. Never return the credential
// until its device and revocation records have committed.
func (s *Server) newSessionToken(ctx context.Context, userID int64, deviceID string) (string, error) {
	data, err := proto.Marshal(&pb.InspectSessionResponse{UserId: userID, DeviceId: deviceID})
	if err != nil {
		return "", err
	}
	key := strconv.FormatInt(userID, 10)
	role := permission.RoleUser
	if s.permissions != nil {
		binding, err := s.permissions.GetSubject(ctx, &permissionpb.GetSubjectRequest{Key: "im:" + key})
		if err != nil {
			return "", err
		}
		if assigned := binding.GetSubject().GetRoleId(); assigned != "" {
			role = assigned
		}
	}
	return s.setSession(ctx, &session.Session{
		Type: "user", Key: key, RbacKey: "im:" + key, Role: role, DeviceId: deviceID, Data: data,
	}, s.config.sessionTTL)
}

func (s *Server) createSession(ctx context.Context, userID, now int64) (string, int64, error) {
	// Expired sessions are useless; drop them opportunistically so the table
	// does not grow without bound. Failure here must not block a login.
	if err := s.store.DeleteExpiredSessions(ctx, userID, now); err != nil {
		slog.Warn("delete expired sessions failed", "user_id", userID, "error", err)
	}
	token, err := s.newSessionToken(ctx, userID, "")
	if err != nil {
		return "", 0, err
	}
	expiresAt := now + int64(s.config.sessionTTL/time.Second)
	session := &model.Session{
		TokenHash: hashSessionToken(token),
		UserId:    userID,
		CreatedAt: now,
		ExpiresAt: expiresAt,
	}
	var insertErr error
	if s.orm == nil {
		insertErr = s.store.InsertSession(ctx, session)
	} else {
		insertErr = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
			if err := fenceSessionIssuance(ctx, tx, userID); err != nil {
				return err
			}
			return insertBoundSession(ctx, tx, session, "")
		})
	}
	if insertErr != nil {
		s.discardSession(ctx, token)
		return "", 0, insertErr
	}
	return token, expiresAt, nil
}

func (s *Server) discardSession(ctx context.Context, token string) {
	cleanup, cancel := context.WithTimeout(context.WithoutCancel(ctx), time.Second)
	defer cancel()
	if err := s.revokeSession(cleanup, hashSessionToken(token)); err != nil {
		slog.Warn("could not invalidate unissued session")
	}
}

// The gateway has already resolved the device and principal. Load only
// business state. Direct internal token callers still require authentication.
func (s *Server) sessionUser(ctx context.Context, token string) (*model.User, error) {
	if actor, ok := rpc.IdentityFromContext(ctx); ok {
		id, valid := userclient.UserID(actor)
		if !valid {
			return nil, ErrUnauthenticated
		}
		if s.orm != nil {
			if err := requireActiveAccount(ctx, s.orm, id); err != nil {
				return nil, err
			}
		}
		u, err := s.store.UserByID(ctx, id)
		if errors.Is(err, ErrNotFound) {
			return nil, ErrUnauthenticated
		}
		return u, err
	}
	token = strings.TrimSpace(token)
	if token == "" || rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, fmt.Errorf("%w: session token is required", ErrUnauthenticated)
	}
	if s.orm != nil {
		var user *model.User
		err := s.orm.Transact(ctx, true, func(tx *db.Tx) error {
			session, err := activeSession(ctx, tx, token, s.now().Unix())
			if err != nil {
				return err
			}
			user, err = db.First[model.User](ctx, tx, equals("id", session.UserId))
			if err == nil && user == nil {
				return ErrUnauthenticated
			}
			return err
		})
		return user, err
	}
	tokenHash := hashSessionToken(token)
	session, err := s.store.SessionByHash(ctx, tokenHash)
	if errors.Is(err, ErrNotFound) {
		return nil, fmt.Errorf("%w: invalid session token", ErrUnauthenticated)
	}
	if err != nil {
		return nil, fmt.Errorf("look up session: %w", err)
	}
	if session.ExpiresAt <= s.now().Unix() {
		if err := s.store.DeleteSession(ctx, tokenHash); err != nil {
			slog.Warn("delete expired session failed", "error", err)
		}
		return nil, fmt.Errorf("%w: session expired", ErrUnauthenticated)
	}
	user, err := s.store.UserByID(ctx, session.UserId)
	if errors.Is(err, ErrNotFound) {
		return nil, fmt.Errorf("%w: user no longer exists", ErrUnauthenticated)
	}
	if err != nil {
		return nil, fmt.Errorf("look up user: %w", err)
	}
	return user, nil
}
