package bot

import (
	"context"
	"regexp"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/session"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"golang.org/x/crypto/bcrypt"
)

var username = regexp.MustCompile("^[a-z][a-z0-9_]{2,31}$")

func (s *Server) AdminCreateMerchant(ctx context.Context, r *pb.AdminRequest) (*pb.AdminResponse, error) {
	if !isCaller(ctx, "admin") {
		return nil, forbidden()
	}
	name := strings.TrimSpace(r.Name)
	account := strings.ToLower(strings.TrimSpace(r.Account))
	if name == "" || len(name) > 128 || !username.MatchString(account) || len(r.Password) < 8 || len(r.Password) > 72 {
		return nil, invalid("invalid merchant account, name or password")
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(r.Password), bcrypt.DefaultCost)
	if err != nil {
		return nil, err
	}
	res := &pb.AdminResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		current, err := db.First[model.Merchant](ctx, tx, eq("account", account))
		if err != nil {
			return err
		}
		if current != nil {
			return conflict()
		}
		out, err := tx.Insert(ctx, &model.Merchant{Account: account, Name: name, PasswordHash: string(hash), Epoch: 1}, "account", "name", "password_hash", "disabled", "epoch")
		if err != nil {
			return err
		}
		res.MerchantId = out.LastInsertID
		return nil
	})
	return res, err
}

func (s *Server) AdminSetMerchantStatus(ctx context.Context, r *pb.AdminRequest) (*pb.AdminResponse, error) {
	if !isCaller(ctx, "admin") {
		return nil, forbidden()
	}
	err := s.db.Transact(ctx, false, func(tx *db.Tx) error {
		m, err := db.First[model.Merchant](ctx, tx, eq("id", r.MerchantId))
		if err != nil {
			return err
		}
		if m == nil {
			return notFound()
		}
		if m.Disabled == r.Disabled {
			return nil
		}
		_, err = tx.Update(ctx, m, db.Set{"disabled": r.Disabled, "epoch": m.Epoch + 1}, eq("id", m.Id))
		if err != nil {
			return err
		}
		return s.invalidate(ctx, s.merchantGuard(m.Id), m.Epoch+1)
	})
	return &pb.AdminResponse{MerchantId: r.MerchantId}, err
}

func (s *Server) AdminBanBot(ctx context.Context, r *pb.AdminRequest) (*pb.AdminResponse, error) {
	if !isCaller(ctx, "admin") {
		return nil, forbidden()
	}
	out := &pb.AdminResponse{}
	err := s.db.Transact(ctx, false, func(tx *db.Tx) error {
		b, err := findBot(ctx, tx, r.BotId)
		if err != nil {
			return err
		}
		out.MerchantId = b.MerchantId
		if b.Banned == r.Disabled {
			return nil
		}
		_, err = tx.Update(ctx, b, db.Set{"banned": r.Disabled, "epoch": b.Epoch + 1}, eq("id", b.Id))
		if err != nil {
			return err
		}
		return s.invalidate(ctx, s.botGuard(b.Id), b.Epoch+1)
	})
	return out, err
}

func (s *Server) MerchantLogin(ctx context.Context, r *pb.MerchantLoginRequest) (*pb.CredentialResponse, error) {
	m, err := db.First[model.Merchant](ctx, s.db, eq("account", strings.ToLower(strings.TrimSpace(r.Account))))
	if err != nil {
		return nil, err
	}
	if m == nil || m.Disabled || bcrypt.CompareHashAndPassword([]byte(m.PasswordHash), []byte(r.Password)) != nil {
		return nil, unauthorized()
	}
	const lifetime = 12 * time.Hour
	expiresAt := time.Now().Add(lifetime).Unix()
	key := strconv.FormatInt(m.Id, 10)
	id, err := session.Set(ctx, s.sessions, &session.Session{
		Type: "merchant", Key: key, RbacKey: "merchant:" + key, Role: "merchant", AccountVersion: m.Epoch,
	}, lifetime)
	if err != nil {
		return nil, err
	}
	tok := "mer_" + id
	if _, err = s.db.Insert(ctx, &model.Session{Digest: digest(id), MerchantId: m.Id, Epoch: m.Epoch, ExpiresAt: expiresAt}); err != nil {
		_ = session.RevokeHash(context.WithoutCancel(ctx), s.sessions, digest(id))
		return nil, err
	}
	return &pb.CredentialResponse{Id: m.Id, SessionToken: tok}, nil
}

func activeMerchant(ctx context.Context, q db.Selector, id int64) (*model.Merchant, error) {
	m, err := db.First[model.Merchant](ctx, q, eq("id", id))
	if err != nil {
		return nil, err
	}
	if m == nil || m.Disabled {
		return nil, unavailable()
	}
	return m, nil
}

func (s *Server) merchant(ctx context.Context, session string) (*model.Merchant, error) {
	if actor, ok := rpc.IdentityFromContext(ctx); ok {
		id, err := strconv.ParseInt(actor.Key, 10, 64)
		if actor.Type != "merchant" || err != nil || id <= 0 || actor.AccountVersion <= 0 {
			return nil, unauthorized()
		}
		m, err := activeMerchant(ctx, s.db, id)
		if err != nil {
			return nil, err
		}
		if m.Epoch != actor.AccountVersion {
			return nil, unauthorized()
		}
		return m, nil
	}
	if isCaller(ctx, "gateway") || !strings.HasPrefix(session, "mer_") {
		return nil, unauthorized()
	}
	v, err := db.First[model.Session](ctx, s.db, eq("digest", digest(strings.TrimPrefix(session, "mer_"))))
	if err != nil {
		return nil, err
	}
	if v == nil || v.ExpiresAt <= time.Now().Unix() {
		return nil, unauthorized()
	}
	m, err := activeMerchant(ctx, s.db, v.MerchantId)
	if err != nil {
		return nil, err
	}
	if v.Epoch != m.Epoch {
		return nil, unauthorized()
	}
	return m, nil
}

func findBot(ctx context.Context, q db.Selector, id string) (*model.Bot, error) {
	b, err := db.First[model.Bot](ctx, q, eq("id", id))
	if err == nil && b == nil {
		err = notFound()
	}
	return b, err
}

func (s *Server) owned(ctx context.Context, tok, id string) (*model.Bot, *model.Merchant, error) {
	m, err := s.merchant(ctx, tok)
	if err != nil {
		return nil, nil, err
	}
	b, err := findBot(ctx, s.db, id)
	if err != nil {
		return nil, nil, err
	}
	if b.MerchantId != m.Id {
		return nil, nil, notFound()
	}
	return b, m, nil
}

func programIdentity(ctx context.Context, tok string) (string, string, error) {
	actor, ok := rpc.IdentityFromContext(ctx)
	if ok {
		if actor.Type != "bot" || actor.Key == "" || actor.SessionHash == "" {
			return "", "", unauthorized()
		}
		return actor.SessionHash, actor.Key, nil
	}
	if isCaller(ctx, "gateway") || !strings.HasPrefix(tok, "bt_") {
		return "", "", unauthorized()
	}
	return digest(strings.TrimPrefix(tok, "bt_")), "", nil
}

func (s *Server) program(ctx context.Context, tok string) (*model.Bot, *model.Merchant, error) {
	hash, id, err := programIdentity(ctx, tok)
	if err != nil {
		return nil, nil, err
	}
	b, err := db.First[model.Bot](ctx, s.db, eq("token_hash", hash))
	if err != nil {
		return nil, nil, err
	}
	if b == nil || b.Disabled || b.Banned || (id != "" && b.Id != id) {
		return nil, nil, unauthorized()
	}
	m, err := activeMerchant(ctx, s.db, b.MerchantId)
	return b, m, err
}

func (s *Server) InspectCredential(ctx context.Context, r *pb.SessionRequest) (*pb.CredentialResponse, error) {
	if !isCaller(ctx, "gateway") {
		return nil, forbidden()
	}
	actor, _ := rpc.IdentityFromContext(ctx)
	if actor.Type == "merchant" {
		m, err := s.merchant(ctx, r.SessionToken)
		if err != nil {
			return nil, err
		}
		return &pb.CredentialResponse{Id: m.Id}, nil
	}
	b, _, err := s.program(ctx, r.SessionToken)
	if err != nil {
		return nil, err
	}
	return &pb.CredentialResponse{Id: b.UserId}, nil
}

func info(b *model.Bot, m *model.Merchant) *pb.Bot {
	return &pb.Bot{
		BotId:          b.Id,
		Username:       b.Username,
		Name:           b.Name,
		Merchant:       m.Name,
		Category:       b.Category,
		AvatarUrl:      b.AvatarUrl,
		Description:    b.Description,
		Listed:         b.Listed,
		Disabled:       b.Banned || b.Disabled,
		CanReadAll:     b.CanReadAll,
		CanSendMessage: b.CanSendMessage,
	}
}

func (s *Server) CreateBot(ctx context.Context, r *pb.CreateBotRequest) (*pb.BotResponse, error) {
	m, err := s.merchant(ctx, r.SessionToken)
	if err != nil {
		return nil, err
	}
	handle := strings.ToLower(strings.TrimPrefix(strings.TrimSpace(r.Username), "@"))
	if !username.MatchString(handle) || strings.TrimSpace(r.Name) == "" || utf8.RuneCountInString(r.Name) > 32 || utf8.RuneCountInString(r.Description) > 200 || len(r.Category) > 80 {
		return nil, invalid("invalid bot profile")
	}
	if err = s.checkURL(r.WebhookUrl); err != nil {
		return nil, err
	}
	if old, err := db.First[model.Bot](ctx, s.db, eq("username", handle)); err != nil {
		return nil, err
	} else if old != nil {
		return nil, conflict()
	}
	b := &model.Bot{
		Id:             s.scoped("bot_", m.Id, handle),
		Username:       handle,
		MerchantId:     m.Id,
		Name:           strings.TrimSpace(r.Name),
		Description:    r.Description,
		Category:       r.Category,
		AvatarUrl:      r.AvatarUrl,
		WebhookUrl:     r.WebhookUrl,
		CanReadAll:     r.CanReadAll,
		CanSendMessage: r.CanSendMessage,
		Epoch:          1,
		Commands:       []byte{},
		Menu:           []byte{},
	}
	u, err := s.users.CreateBotAccount(ctx, &userpb.CreateBotAccountRequest{BotId: b.Id, Name: b.Name, Description: b.Description, AvatarUrl: b.AvatarUrl})
	if err != nil {
		return nil, err
	}
	b.UserId = u.Profile.Id
	tok, err := s.newProgramToken(ctx, b)
	if err != nil {
		return nil, err
	}
	b.TokenHash = digest(strings.TrimPrefix(tok, "bt_"))
	if _, err = s.db.Insert(ctx, b); err != nil {
		_ = session.RevokeHash(context.WithoutCancel(ctx), s.sessions, b.TokenHash)
		return nil, err
	}
	return &pb.BotResponse{Bot: info(b, m), Token: tok, WebhookSecret: s.signingKey(b)}, nil
}

func (s *Server) updateBotAccess(ctx context.Context, b *model.Bot, set db.Set) error {
	return s.db.Transact(ctx, false, func(tx *db.Tx) error {
		updated, err := tx.Update(ctx, b, set, eq("id", b.Id), eq("epoch", b.Epoch))
		if err != nil {
			return err
		}
		if updated.RowsAffected != 1 {
			return conflict()
		}
		if _, changed := set["epoch"]; changed {
			return s.invalidate(ctx, s.botGuard(b.Id), b.Epoch+1)
		}
		return nil
	})
}

func (s *Server) SetListing(ctx context.Context, r *pb.ListingRequest) (*pb.BotResponse, error) {
	b, m, err := s.owned(ctx, r.SessionToken, r.BotId)
	if err != nil {
		return nil, err
	}
	set := db.Set{"listed": r.Listed, "disabled": r.Disabled}
	if r.WebhookUrl != nil {
		if err = s.checkURL(*r.WebhookUrl); err != nil {
			return nil, err
		}
		set["webhook_url"] = *r.WebhookUrl
	}
	if r.WebhookUrl != nil || b.Disabled != r.Disabled {
		set["epoch"] = b.Epoch + 1
	}
	if err = s.updateBotAccess(ctx, b, set); err != nil {
		return nil, err
	}
	b.Listed = r.Listed
	b.Disabled = r.Disabled
	return &pb.BotResponse{Bot: info(b, m)}, nil
}

// Program credentials do not have a login timeout. A rotated or disabled
// credential still has to match the current digest and state in program().
func (s *Server) newProgramToken(ctx context.Context, b *model.Bot) (string, error) {
	id, err := session.Set(ctx, s.sessions, &session.Session{
		Type: "bot", Key: b.Id, Role: "bot", RbacKey: "bot:" + strconv.FormatInt(b.UserId, 10),
	}, session.NoExpiry)
	if err != nil {
		return "", err
	}
	return "bt_" + id, nil
}

func (s *Server) RotateToken(ctx context.Context, r *pb.ManageRequest) (*pb.BotResponse, error) {
	b, m, err := s.owned(ctx, r.SessionToken, r.BotId)
	if err != nil {
		return nil, err
	}
	tok, err := s.newProgramToken(ctx, b)
	if err != nil {
		return nil, err
	}
	oldHash := b.TokenHash
	b.TokenHash = digest(strings.TrimPrefix(tok, "bt_"))
	err = s.updateBotAccess(ctx, b, db.Set{"token_hash": b.TokenHash, "epoch": b.Epoch + 1})
	if err != nil {
		_ = session.RevokeHash(context.WithoutCancel(ctx), s.sessions, b.TokenHash)
		return nil, err
	}
	// The live digest comparison in program() already rejects the old token.
	// Cleanup failure must not hide the only copy of the replacement.
	_ = session.RevokeHash(ctx, s.sessions, oldHash)
	return &pb.BotResponse{Bot: info(b, m), Token: tok, WebhookSecret: s.signingKey(b)}, nil
}

func (s *Server) CreateInvitation(ctx context.Context, r *pb.InviteRequest) (*pb.InvitationResponse, error) {
	b, _, err := s.owned(ctx, r.SessionToken, r.BotId)
	if err != nil {
		return nil, err
	}
	count := r.MaxUses
	if count == 0 {
		count = 1
	}
	until := r.ExpiresAtMs
	if until == 0 {
		until = time.Now().Add(7 * 24 * time.Hour).UnixMilli()
	}
	if count < 1 || count > 10000 || until <= nowMS() || (r.Scope != "" && r.Scope != "private" && r.Scope != "group") {
		return nil, invalid("invalid invitation settings")
	}
	code := random("bi_")
	_, err = s.db.Insert(ctx, &model.Invite{Digest: digest(code), BotId: b.Id, MaxUses: count, Scope: r.Scope, ExpiresAtMs: until})
	return &pb.InvitationResponse{InvitationCode: code}, err
}

func (s *Server) DisableInvitation(ctx context.Context, r *pb.InviteRequest) (*pb.InvitationResponse, error) {
	b, _, err := s.owned(ctx, r.SessionToken, r.BotId)
	if err != nil {
		return nil, err
	}
	_, err = s.db.Update(ctx, &model.Invite{}, db.Set{"disabled": true}, eq("digest", digest(r.InvitationCode)), eq("bot_id", b.Id))
	return &pb.InvitationResponse{}, err
}

func (s *Server) ListOwnedBots(ctx context.Context, r *pb.SessionRequest) (*pb.BotsResponse, error) {
	m, err := s.merchant(ctx, r.SessionToken)
	if err != nil {
		return nil, err
	}
	var rows []model.Bot
	if err = s.db.Select(ctx, &rows, db.Query{Where: []db.Where{eq("merchant_id", m.Id)}}); err != nil {
		return nil, err
	}
	res := &pb.BotsResponse{}
	for i := range rows {
		res.Bots = append(res.Bots, info(&rows[i], m))
	}
	return res, nil
}

func (s *Server) MerchantLogout(ctx context.Context, req *pb.SessionRequest) (*pb.CredentialResponse, error) {
	if _, err := s.merchant(ctx, req.SessionToken); err != nil {
		return nil, err
	}
	hash := digest(strings.TrimPrefix(req.SessionToken, "mer_"))
	if actor, ok := rpc.IdentityFromContext(ctx); ok {
		hash = actor.SessionHash
	}
	if err := session.RevokeHash(ctx, s.sessions, hash); err != nil {
		return nil, err
	}
	_, err := s.db.Delete(ctx, &model.Session{}, eq("digest", hash))
	return &pb.CredentialResponse{}, err
}

func (s *Server) UpdateBot(ctx context.Context, req *pb.UpdateBotRequest) (*pb.BotResponse, error) {
	b, m, err := s.owned(ctx, req.SessionToken, req.BotId)
	if err != nil {
		return nil, err
	}
	name := strings.TrimSpace(req.Name)
	if name == "" || utf8.RuneCountInString(name) > 32 || utf8.RuneCountInString(req.Description) > 200 || len(req.Category) > 80 {
		return nil, invalid("invalid bot profile")
	}
	// Upsert the reserved account without giving it an IM password or session.
	user, err := s.users.CreateBotAccount(ctx, &userpb.CreateBotAccountRequest{BotId: b.Id, Name: name, Description: req.Description, AvatarUrl: req.AvatarUrl})
	if err != nil {
		return nil, err
	}
	if user.Profile.Id != b.UserId {
		return nil, conflict()
	}
	b.Name = user.Profile.Name
	b.Description = user.Profile.Signature
	b.AvatarUrl = user.Profile.AvatarUrl
	b.Category = req.Category
	_, err = s.db.Update(ctx, b, db.Set{"name": b.Name, "description": b.Description, "avatar_url": b.AvatarUrl, "category": b.Category}, eq("id", b.Id))
	return &pb.BotResponse{Bot: info(b, m)}, err
}
