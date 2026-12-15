package message

import (
	"context"
	"fmt"
	"os"

	db "github.com/nyan233/airim/infra/service/database/client"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	contact "github.com/nyan233/airim/service/contact/client"
	group "github.com/nyan233/airim/service/group/client"
	keyclient "github.com/nyan233/airim/service/key/client"
	media "github.com/nyan233/airim/service/media/client"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

type Server struct {
	db       *db.ORM
	users    *user.Client
	contacts *contact.Client
	groups   *group.Client
	keys     *keyclient.Client
	media    *media.Client
	mqtt     *mqtt.Client
}

func NewFromEnv(ctx context.Context) (*Server, error) {
	s := &Server{
		db: db.NewORM(os.Getenv("AIRIM_DATABASE_ADDR")), users: user.NewClient(os.Getenv("AIRIM_USER_ADDR")),
		contacts: contact.NewClient(os.Getenv("AIRIM_CONTACT_ADDR")), mqtt: mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR")),
		groups: group.NewClient(os.Getenv("AIRIM_GROUP_ADDR")), keys: keyclient.NewClient(os.Getenv("AIRIM_KEY_ADDR")),
		media: media.NewClient(os.Getenv("AIRIM_MEDIA_ADDR")),
	}
	err := s.db.Migrate(ctx,
		`CREATE TABLE IF NOT EXISTS message_conversations (
			id INTEGER PRIMARY KEY AUTO_INCREMENT, low_id INTEGER NOT NULL, high_id INTEGER NOT NULL, latest_msg_id INTEGER NOT NULL
		)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS message_pair ON message_conversations(low_id, high_id)`,
		`CREATE INDEX IF NOT EXISTS message_low ON message_conversations(low_id, id)`,
		`CREATE INDEX IF NOT EXISTS message_high ON message_conversations(high_id, id)`,
		`CREATE TABLE IF NOT EXISTS message_meta (
			record_key TEXT PRIMARY KEY, conversation_id INTEGER NOT NULL, msg_id INTEGER NOT NULL, sender_id INTEGER NOT NULL,
			client_msg_id TEXT NOT NULL, kind INTEGER NOT NULL, fingerprint TEXT NOT NULL,
			sent_at_ms INTEGER NOT NULL, revoked_at_ms INTEGER NOT NULL
		)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS message_sequence ON message_meta(conversation_id, msg_id)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS message_retry ON message_meta(conversation_id, sender_id, client_msg_id)`,
		`CREATE TABLE IF NOT EXISTS message_payloads (record_key TEXT PRIMARY KEY, data BLOB NOT NULL)`,
		`CREATE TABLE IF NOT EXISTS message_group_streams (
			id INTEGER PRIMARY KEY AUTO_INCREMENT, group_id TEXT NOT NULL, latest_msg_id INTEGER NOT NULL
		)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS message_group_id ON message_group_streams(group_id)`,
		`CREATE TABLE IF NOT EXISTS message_group_outbox (
			id TEXT PRIMARY KEY, group_id TEXT NOT NULL, msg_id INTEGER NOT NULL, event_type TEXT NOT NULL,
			due_at_ms INTEGER NOT NULL, after_user_id INTEGER NOT NULL
		)`,
		`CREATE INDEX IF NOT EXISTS message_group_due ON message_group_outbox(due_at_ms)`,
		`CREATE TABLE IF NOT EXISTS message_device_cursors (record_key TEXT PRIMARY KEY, synced_through INTEGER NOT NULL)`,
		`CREATE TABLE IF NOT EXISTS message_read_state (record_key TEXT PRIMARY KEY, state BLOB NOT NULL)`,
		`CREATE TABLE IF NOT EXISTS message_outbox (
			id TEXT PRIMARY KEY, user_id INTEGER NOT NULL, peer_id INTEGER NOT NULL, msg_id INTEGER NOT NULL,
			event_type TEXT NOT NULL, due_at_ms INTEGER NOT NULL
		)`,
		`CREATE INDEX IF NOT EXISTS message_outbox_due ON message_outbox(due_at_ms)`,
		`ALTER TABLE message_meta ADD COLUMN IF NOT EXISTS last_block_id INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE message_meta ADD COLUMN IF NOT EXISTS is_finished BOOLEAN NOT NULL DEFAULT FALSE`,
		`ALTER TABLE message_meta ADD COLUMN IF NOT EXISTS finished_normally BOOLEAN NOT NULL DEFAULT FALSE`,
		`ALTER TABLE message_meta ADD COLUMN IF NOT EXISTS installation_id TEXT NOT NULL DEFAULT ''`,
		`ALTER TABLE message_meta ADD COLUMN IF NOT EXISTS initiator_id INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE message_meta ADD COLUMN IF NOT EXISTS total_bytes INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE message_group_outbox ADD COLUMN IF NOT EXISTS block_id INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE message_outbox ADD COLUMN IF NOT EXISTS block_id INTEGER NOT NULL DEFAULT 0`,
		`CREATE INDEX IF NOT EXISTS message_unfinished ON message_meta(kind, is_finished, sent_at_ms, record_key)`,
		`CREATE TABLE IF NOT EXISTS message_multi_block (
    record_key TEXT PRIMARY KEY, conversation_id INTEGER NOT NULL, msg_id INTEGER NOT NULL, block_id INTEGER NOT NULL,
    client_block_id TEXT NOT NULL, fingerprint TEXT NOT NULL, kind INTEGER NOT NULL, content BLOB NOT NULL,
    resource_id TEXT NOT NULL, is_end BOOLEAN NOT NULL, created_at_ms INTEGER NOT NULL)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS message_blocks ON message_multi_block(conversation_id,msg_id,block_id)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS message_blocks_retry ON message_multi_block(conversation_id,msg_id,client_block_id)`,
		`CREATE INDEX IF NOT EXISTS message_block_media ON message_multi_block(conversation_id,msg_id,resource_id)`,
		`CREATE TABLE IF NOT EXISTS message_bot_outbox (record_key TEXT PRIMARY KEY,event_type TEXT NOT NULL,payload BLOB NOT NULL,due_at_ms INTEGER NOT NULL)`,
		`CREATE INDEX IF NOT EXISTS message_bot_due ON message_bot_outbox(due_at_ms)`,
	)
	return s, err
}

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func key(conversationID, id int64) string { return fmt.Sprintf("%d:%d", conversationID, id) }

func findConversation(ctx context.Context, dbRead db.Selector, a, b int64) (*model.Conversation, error) {
	return db.First[model.Conversation](ctx, dbRead, eq("low_id", min(a, b)), eq("high_id", max(a, b)))
}

func (s *Server) identity(ctx context.Context, token string, peer int64) (*userpb.InspectSessionResponse, error) {
	identity, err := s.users.InspectSession(ctx, &userpb.InspectSessionRequest{SessionToken: token})
	if err != nil {
		return nil, err
	}
	if peer <= 0 || peer == identity.UserId {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid peer_id")
	}
	return identity, nil
}

func getEntry(ctx context.Context, tx db.Selector, viewer int64, device string, row *model.Meta) (*pb.Entry, error) {
	entry := &pb.Entry{
		MsgId: row.MsgId, SenderId: row.SenderId, SentAtMs: row.SentAtMs, RevokedAtMs: row.RevokedAtMs,
	}
	if viewer == row.SenderId {
		entry.ClientMsgId = row.ClientMsgId
	}
	if row.RevokedAtMs != 0 {
		return entry, nil
	}
	if pb.Kind(row.Kind) == pb.Kind_KIND_MULTI_BLOCK {
		entry.Kind = pb.Kind_KIND_MULTI_BLOCK
		entry.LastBlockId = row.LastBlockId
		return entry, nil
	}
	body, err := db.First[model.Payload](ctx, tx, eq("record_key", row.Key))
	if err != nil {
		return nil, err
	}
	if body == nil {
		return nil, fmt.Errorf("message %s has no content", row.Key)
	}
	content := &pb.MessageContent{}
	if err := proto.Unmarshal(body.Data, content); err != nil {
		return nil, fmt.Errorf("decode message %s: %w", row.Key, err)
	}
	entry.Kind, entry.Content = pb.Kind(row.Kind), contentForDevice(content, device)
	return entry, nil
}
