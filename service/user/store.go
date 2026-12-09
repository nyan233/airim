package user

import (
	"context"
	"fmt"

	database "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/user/client/model"
)

// Store persists accounts and sessions. The production implementation talks to
// the database service; tests provide an in-memory implementation.
type Store interface {
	InsertUser(ctx context.Context, user *model.User) (int64, error)
	UserByAccount(ctx context.Context, account string) (*model.User, error)
	UserByID(ctx context.Context, id int64) (*model.User, error)
	UpdateUser(ctx context.Context, id int64, set database.Set) error

	InsertSession(ctx context.Context, session *model.Session) error
	SessionByHash(ctx context.Context, tokenHash string) (*model.Session, error)
	DeleteSession(ctx context.Context, tokenHash string) error
	DeleteExpiredSessions(ctx context.Context, userID, before int64) error
}

type databaseStore struct {
	orm *database.ORM
}

// insertUserColumns deliberately omits id so the database assigns the
// AUTO_INCREMENT primary key.
var insertUserColumns = []string{
	"account", "password_hash", "name", "avatar_url", "gender",
	"signature", "mood", "created_at", "updated_at",
}

func (s *databaseStore) InsertUser(ctx context.Context, user *model.User) (int64, error) {
	result, err := s.orm.Insert(ctx, user, insertUserColumns...)
	if err != nil {
		return 0, err
	}
	return result.LastInsertID, nil
}

func (s *databaseStore) UserByAccount(ctx context.Context, account string) (*model.User, error) {
	users := make([]model.User, 0, 1)
	err := s.orm.Select(ctx, &users, database.Query{
		Where: []database.Where{{Column: "account", Comparison: database.Equal, Value: account}},
		Limit: limitOne(),
	})
	if err != nil {
		return nil, err
	}
	if len(users) == 0 {
		return nil, fmt.Errorf("%w: user", ErrNotFound)
	}
	return &users[0], nil
}

func (s *databaseStore) UserByID(ctx context.Context, id int64) (*model.User, error) {
	users := make([]model.User, 0, 1)
	err := s.orm.Select(ctx, &users, database.Query{
		Where: []database.Where{{Column: "id", Comparison: database.Equal, Value: id}},
		Limit: limitOne(),
	})
	if err != nil {
		return nil, err
	}
	if len(users) == 0 {
		return nil, fmt.Errorf("%w: user", ErrNotFound)
	}
	return &users[0], nil
}

func (s *databaseStore) UpdateUser(ctx context.Context, id int64, set database.Set) error {
	result, err := s.orm.Update(ctx, &model.User{}, set,
		database.Where{Column: "id", Comparison: database.Equal, Value: id})
	if err != nil {
		return err
	}
	if result.RowsAffected == 0 {
		return fmt.Errorf("%w: user", ErrNotFound)
	}
	return nil
}

func (s *databaseStore) InsertSession(ctx context.Context, session *model.Session) error {
	_, err := s.orm.Insert(ctx, session)
	return err
}

func (s *databaseStore) SessionByHash(ctx context.Context, tokenHash string) (*model.Session, error) {
	sessions := make([]model.Session, 0, 1)
	err := s.orm.Select(ctx, &sessions, database.Query{
		Where: []database.Where{{Column: "token_hash", Comparison: database.Equal, Value: tokenHash}},
		Limit: limitOne(),
	})
	if err != nil {
		return nil, err
	}
	if len(sessions) == 0 {
		return nil, fmt.Errorf("%w: session", ErrNotFound)
	}
	return &sessions[0], nil
}

func (s *databaseStore) DeleteSession(ctx context.Context, tokenHash string) error {
	_, err := s.orm.Delete(ctx, &model.Session{},
		database.Where{Column: "token_hash", Comparison: database.Equal, Value: tokenHash})
	return err
}

func (s *databaseStore) DeleteExpiredSessions(ctx context.Context, userID, before int64) error {
	_, err := s.orm.Delete(ctx, &model.Session{},
		database.Where{Column: "user_id", Comparison: database.Equal, Value: userID},
		database.Where{Column: "expires_at", Comparison: database.Less, Value: before})
	return err
}

func limitOne() *uint32 {
	one := uint32(1)
	return &one
}

// schemaStatements are idempotent DDL executed at startup through
// database.Raw. The database service only exposes a single statement per Raw
// call, so each statement is kept separate.
var schemaStatements = []string{
	`CREATE TABLE IF NOT EXISTS users (
		id INTEGER PRIMARY KEY AUTO_INCREMENT,
		account TEXT NOT NULL,
		password_hash TEXT NOT NULL,
		name TEXT NOT NULL,
		avatar_url TEXT NOT NULL DEFAULT '',
		gender TEXT NOT NULL DEFAULT '',
		signature TEXT NOT NULL DEFAULT '',
		mood TEXT NOT NULL DEFAULT '',
		created_at INTEGER NOT NULL,
		updated_at INTEGER NOT NULL
	)`,
	`CREATE UNIQUE INDEX IF NOT EXISTS users_account ON users(account)`,
	`CREATE TABLE IF NOT EXISTS user_sessions (
		token_hash TEXT PRIMARY KEY,
		user_id INTEGER NOT NULL,
		created_at INTEGER NOT NULL,
		expires_at INTEGER NOT NULL
	)`,
	`CREATE INDEX IF NOT EXISTS user_sessions_user ON user_sessions(user_id)`,
	`CREATE INDEX IF NOT EXISTS user_sessions_expires ON user_sessions(expires_at)`,
	`CREATE TABLE IF NOT EXISTS user_session_devices (
		token_hash TEXT PRIMARY KEY, device_id TEXT NOT NULL, expires_at INTEGER NOT NULL
	)`,
	`CREATE INDEX IF NOT EXISTS user_session_devices_expiry ON user_session_devices(expires_at)`,
	`CREATE INDEX IF NOT EXISTS user_session_devices_active ON user_session_devices(device_id, expires_at)`,
	`CREATE TABLE IF NOT EXISTS user_account_controls (user_id INTEGER PRIMARY KEY, disabled BOOLEAN NOT NULL, version INTEGER NOT NULL)`,
	`CREATE TABLE IF NOT EXISTS user_conversation_preferences (
		record_key TEXT PRIMARY KEY, user_id INTEGER NOT NULL, peer_id INTEGER NOT NULL,
		pinned BOOLEAN NOT NULL, muted BOOLEAN NOT NULL, hidden BOOLEAN NOT NULL,
		blocked BOOLEAN NOT NULL, share_read_receipts BOOLEAN NOT NULL
	)`,
}

func migrate(ctx context.Context, orm *database.ORM) error {
	return orm.Migrate(ctx, schemaStatements...)
}
