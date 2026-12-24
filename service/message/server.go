package message

import (
	"context"
	"fmt"
	"os"

	db "github.com/nyan233/airim/infra/database"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	bot "github.com/nyan233/airim/service/bot/client"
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
	direct   directDelivery
	bots     botPublisher
	db       *db.ORM
	users    *user.Client
	contacts *contact.Client
	groups   *group.Client
	keys     *keyclient.Client
	media    *media.Client
	mqtt     *mqtt.Client
}

func NewFromEnv(ctx context.Context) (*Server, error) {
	store, err := openStore(ctx, false)
	if err != nil {
		return nil, err
	}
	return &Server{
		bots:   bot.NewClient(os.Getenv("AIRIM_BOT_ADDR")),
		direct: directDelivery{bus: mq.NewClient(os.Getenv("AIRIM_MQ_ADDR")), wake: make(chan struct{}, 1)},
		db:     store, users: user.NewClient(os.Getenv("AIRIM_USER_ADDR")),
		contacts: contact.NewClient(os.Getenv("AIRIM_CONTACT_ADDR")), mqtt: mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR")),
		groups: group.NewClient(os.Getenv("AIRIM_GROUP_ADDR")), keys: keyclient.NewClient(os.Getenv("AIRIM_KEY_ADDR")),
		media: media.NewClient(os.Getenv("AIRIM_MEDIA_ADDR")),
	}, nil
}

func (s *Server) Close() { _ = s.db.Close() }

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func key(conversationID, id int64) string { return fmt.Sprintf("%d:%d", conversationID, id) }

func selectByKeys[Row db.Model, V any](ctx context.Context, tx *db.Tx, column string, byKey map[string]V) ([]Row, error) {
	if len(byKey) == 0 {
		return nil, nil
	}
	keys := make([]string, 0, len(byKey))
	for k := range byKey {
		keys = append(keys, k)
	}
	var rows []Row
	err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{db.In(column, keys)}})
	return rows, err
}

func findConversation(ctx context.Context, dbRead db.Selector, a, b int64) (*model.Conversation, error) {
	return db.First[model.Conversation](ctx, dbRead, eq("low_id", min(a, b)), eq("high_id", max(a, b)))
}

func (s *Server) identity(ctx context.Context, token string, peer int64) (*userpb.InspectSessionResponse, error) {
	identity, err := s.users.Identity(ctx, token)
	if err != nil {
		return nil, err
	}
	if peer <= 0 || peer == identity.UserId {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid peer_id")
	}
	return identity, nil
}

func getEntry(ctx context.Context, tx *db.Tx, viewer int64, device string, row *model.Meta) (*pb.Entry, error) {
	entries, err := getEntries(ctx, tx, viewer, device, []*model.Meta{row})
	if err != nil {
		return nil, err
	}
	return entries[0], nil
}

// Preserve the metadata order for both forward sync and reverse history.
func getEntries(ctx context.Context, tx *db.Tx, viewer int64, device string, rows []*model.Meta) ([]*pb.Entry, error) {
	entries := make([]*pb.Entry, len(rows))
	pending := make(map[string]*pb.Entry, len(rows))
	for i, row := range rows {
		entry := &pb.Entry{
			MsgId: row.MsgId, SenderId: row.SenderId, SentAtMs: row.SentAtMs, RevokedAtMs: row.RevokedAtMs,
		}
		entries[i] = entry
		if viewer == row.SenderId {
			entry.ClientMsgId = row.ClientMsgId
		}
		if row.RevokedAtMs != 0 {
			continue
		}
		entry.Kind = pb.Kind(row.Kind)
		if entry.Kind == pb.Kind_KIND_MULTI_BLOCK {
			entry.LastBlockId = row.LastBlockId
			continue
		}
		pending[row.Key] = entry
	}
	bodies, err := selectByKeys[model.Payload](ctx, tx, "record_key", pending)
	if err != nil {
		return nil, err
	}
	for _, body := range bodies {
		content := &pb.MessageContent{}
		if err := proto.Unmarshal(body.Data, content); err != nil {
			return nil, fmt.Errorf("decode message %s: %w", body.Key, err)
		}
		pending[body.Key].Content = contentForDevice(content, device)
		delete(pending, body.Key)
	}
	for key := range pending {
		return nil, fmt.Errorf("message %s has no content", key)
	}
	return entries, nil
}
