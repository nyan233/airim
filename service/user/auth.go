package user

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"strconv"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/infra/session"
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

// Logout deletes the session associated with the token. It is idempotent so a
// stale token does not turn a client-side logout into an error.
func (s *Server) Logout(ctx context.Context, req *pb.LogoutRequest) (*pb.LogoutResponse, error) {
	token := strings.TrimSpace(req.GetSessionToken())
	if token == "" {
		return &pb.LogoutResponse{}, nil
	}
	if s.orm != nil {
		err := s.orm.Transact(ctx, false, func(tx *db.Tx) error {
			return removeSession(ctx, tx, hashSessionToken(token))
		})
		return &pb.LogoutResponse{}, err
	}
	if err := s.store.DeleteSession(ctx, hashSessionToken(token)); err != nil {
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

// Reserve a new ID once, outside retried database writes. Only a committed
// business session can authorize a request, even if Set succeeded earlier.
func (s *Server) newSessionToken(ctx context.Context, userID int64, deviceID string) (string, error) {
	data, err := proto.Marshal(&pb.InspectSessionResponse{UserId: userID, DeviceId: deviceID})
	if err != nil {
		return "", err
	}
	key := strconv.FormatInt(userID, 10)
	return s.setSession(ctx, &session.Session{
		Type: "user", Key: key, RbacKey: "im:" + key, Data: data,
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
		return "", 0, insertErr
	}
	return token, expiresAt, nil
}

// sessionUser resolves a session token to the owning user and rejects expired
// sessions.
func (s *Server) sessionUser(ctx context.Context, token string) (*model.User, error) {
	token = strings.TrimSpace(token)
	if token == "" {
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
