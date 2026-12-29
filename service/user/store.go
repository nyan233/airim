package user

import (
	"context"
	"fmt"

	database "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/user/client/model"
)

// Store persists accounts, invitations and sessions. The production store uses PostgreSQL.
type Store interface {
	// InsertUserWithInvitation commits account creation and invitation consumption together.
	InsertUserWithInvitation(ctx context.Context, user *model.User, code string) (int64, error)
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

func (s *databaseStore) InsertUserWithInvitation(ctx context.Context, user *model.User, code string) (int64, error) {
	var id int64
	err := s.orm.Transact(ctx, false, func(tx *database.Tx) error {
		invitation, err := database.First[model.InvitationCode](ctx, tx, equals("code", code))
		if err != nil {
			return err
		}
		if err := availableInvitation(invitation); err != nil {
			return err
		}

		existing, err := database.First[model.User](ctx, tx, equals("account", user.Account))
		if err != nil {
			return err
		}
		if existing != nil {
			return fmt.Errorf("%w: account already exists", ErrConflict)
		}
		// The unique-index write conflicts if another transaction inserted
		// this account after our snapshot, causing Transact to retry.
		result, err := tx.Insert(ctx, user, insertUserColumns...)
		if err != nil {
			return err
		}
		id = result.LastInsertID
		return updateAvailableInvitation(ctx, tx, code, database.Set{"used_by_user_id": id, "used_at": user.CreatedAt})
	})
	if err != nil {
		return 0, err
	}
	return id, nil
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

// schemaStatements are idempotent DDL executed at startup.
var schemaStatements = []string{
	`CREATE TABLE IF NOT EXISTS user_push_endpoints (
        device_id TEXT PRIMARY KEY, user_id INTEGER NOT NULL, platform TEXT NOT NULL, app_id TEXT NOT NULL,
        installation_hash TEXT NOT NULL, fid_hash TEXT NOT NULL, encrypted_fid BLOB NOT NULL,
        locale TEXT NOT NULL, permission BOOLEAN NOT NULL, binding_ref TEXT NOT NULL, bound_at_ms INTEGER NOT NULL
    )`,
	`CREATE UNIQUE INDEX IF NOT EXISTS user_push_ref ON user_push_endpoints(binding_ref)`,
	`CREATE UNIQUE INDEX IF NOT EXISTS user_push_fid ON user_push_endpoints(fid_hash)`,
	`CREATE UNIQUE INDEX IF NOT EXISTS user_push_install ON user_push_endpoints(installation_hash)`,
	`CREATE TABLE IF NOT EXISTS user_discovery_keys (purpose TEXT PRIMARY KEY, secret BLOB NOT NULL)`,
	`CREATE TABLE IF NOT EXISTS user_contact_codes (user_id INTEGER PRIMARY KEY, generated_at INTEGER NOT NULL, expires_at INTEGER NOT NULL, nonce BLOB NOT NULL, proof_hash BLOB NOT NULL)`,
	`CREATE TABLE IF NOT EXISTS users (
		id INTEGER PRIMARY KEY AUTO_INCREMENT,
		account TEXT NOT NULL,
		password_hash TEXT NOT NULL,
		name TEXT NOT NULL,
		avatar_url TEXT NOT NULL DEFAULT '',
		avatar_file_id TEXT NOT NULL DEFAULT '',
		gender TEXT NOT NULL DEFAULT '',
		signature TEXT NOT NULL DEFAULT '',
		mood TEXT NOT NULL DEFAULT '',
		created_at INTEGER NOT NULL,
		updated_at INTEGER NOT NULL
	)`,
	`ALTER TABLE users ADD COLUMN IF NOT EXISTS background_palette TEXT NOT NULL DEFAULT ''`,
	`ALTER TABLE users ADD COLUMN IF NOT EXISTS background_pattern TEXT NOT NULL DEFAULT ''`,
	`ALTER TABLE users ADD COLUMN IF NOT EXISTS background_file_id TEXT NOT NULL DEFAULT ''`,
	`ALTER TABLE users ADD COLUMN IF NOT EXISTS background_url TEXT NOT NULL DEFAULT ''`,
	`ALTER TABLE users ADD COLUMN IF NOT EXISTS background_updated_at INTEGER NOT NULL DEFAULT 0`,
	`CREATE INDEX IF NOT EXISTS users_name ON users(name,id)`,
	`CREATE UNIQUE INDEX IF NOT EXISTS users_account ON users(account)`,
	`CREATE TABLE IF NOT EXISTS user_invitation_codes (
		code TEXT PRIMARY KEY,
		created_at INTEGER NOT NULL,
		created_by_admin_id INTEGER NOT NULL,
		disabled BOOLEAN NOT NULL,
		used_by_user_id INTEGER NOT NULL,
		used_at INTEGER NOT NULL,
		disabled_at INTEGER NOT NULL
	)`,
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
	`CREATE TABLE IF NOT EXISTS user_chat_defaults (
		user_id INTEGER PRIMARY KEY, share_read_receipts BOOLEAN NOT NULL, e2ee BOOLEAN NOT NULL
	)`,
	`CREATE TABLE IF NOT EXISTS user_conversation_preferences (
		record_key TEXT PRIMARY KEY, user_id INTEGER NOT NULL, peer_id INTEGER NOT NULL,
		pinned BOOLEAN NOT NULL, muted BOOLEAN NOT NULL, hidden BOOLEAN NOT NULL,
		blocked BOOLEAN NOT NULL, share_read_receipts BOOLEAN, e2ee BOOLEAN
	)`,
	`ALTER TABLE user_conversation_preferences ADD COLUMN IF NOT EXISTS block_version INTEGER NOT NULL DEFAULT 0`,
	`ALTER TABLE user_conversation_preferences ADD COLUMN IF NOT EXISTS e2ee BOOLEAN`,
	`CREATE TABLE IF NOT EXISTS user_policy_outbox (event_id TEXT PRIMARY KEY,user_id INTEGER NOT NULL,due_at_ms INTEGER NOT NULL)`,
}

func migrate(ctx context.Context, orm *database.ORM) error {
	if err := orm.Migrate(ctx, schemaStatements...); err != nil {
		return err
	}
	// PostgreSQL upgrade for pre-defaults tables. NULL inherits. Retain both
	// true and false: an existing false may be an explicit privacy choice.
	return orm.Migrate(ctx, `ALTER TABLE user_conversation_preferences ALTER COLUMN share_read_receipts DROP NOT NULL`)
}
