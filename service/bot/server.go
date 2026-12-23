package bot

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"net/http"
	"os"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	meta "github.com/nyan233/airim/infra/service/metakv/client"
	metapb "github.com/nyan233/airim/infra/service/metakv/client/pb"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/infra/session"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	contact "github.com/nyan233/airim/service/contact/client"
	group "github.com/nyan233/airim/service/group/client"
	media "github.com/nyan233/airim/service/media/client"
	message "github.com/nyan233/airim/service/message/client"
	msg "github.com/nyan233/airim/service/message/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

type messageClient interface {
	SendAsBot(context.Context, *msg.BotSendRequest) (*msg.MessageResponse, error)
	AppendBlock(context.Context, *msg.AppendBlockRequest) (*msg.BlockResponse, error)
	FinishStream(context.Context, *msg.FinishStreamRequest) (*msg.BlockResponse, error)
	GetBotVisibleMessage(context.Context, *msg.BotEvent) (*msg.MessageResponse, error)
	GetConversationBoundary(context.Context, *msg.BotEvent) (*msg.BoundaryResponse, error)
}

type Server struct {
	statePrefix  string
	webhooks     *webhookMetrics
	bus          mq.NotificationBus
	webhookWake  mq.OutboxWake
	sessions     valkey.Client
	db           *db.ORM
	users        *user.Client
	groups       *group.Client
	contacts     *contact.Client
	messages     messageClient
	media        *media.Client
	master       []byte
	http         *http.Client
	localWebhook string
}

func NewFromEnv(ctx context.Context) (_ *Server, err error) {
	orm, err := db.Open(ctx)
	if err != nil {
		return nil, err
	}
	defer func() {
		if err != nil {
			_ = orm.Close()
		}
	}()
	s := &Server{
		bus:          mq.NewClient(os.Getenv("AIRIM_MQ_ADDR")),
		webhookWake:  make(mq.OutboxWake, 1),
		media:        media.NewClient(os.Getenv("AIRIM_MEDIA_ADDR")),
		db:           orm,
		users:        user.NewClient(os.Getenv("AIRIM_USER_ADDR")),
		contacts:     contact.NewClient(os.Getenv("AIRIM_CONTACT_ADDR")),
		groups:       group.NewClient(os.Getenv("AIRIM_GROUP_ADDR")),
		messages:     message.NewClient(os.Getenv("AIRIM_MESSAGE_ADDR")),
		localWebhook: os.Getenv("AIRIM_BOT_DEV_WEBHOOK"),
	}
	if err := s.db.Migrate(ctx, schema...); err != nil {
		return nil, err
	}
	master, err := masterKey(ctx)
	if err != nil {
		return nil, err
	}
	s.master = master
	s.http = s.webhookClient()
	s.sessions, err = session.Open()
	if err != nil {
		return nil, err
	}
	if err = s.indexExistingResources(ctx); err != nil {
		s.sessions.Close()
		return nil, err
	}
	s.webhooks = newWebhookMetrics(ctx)
	return s, nil
}

func (s *Server) Close() {
	s.sessions.Close()
	_ = s.db.Close()
}

// All replicas must use one durable secret. Keep development bootstrap separate
// from business tables and allow production to provide a managed key instead.
func masterKey(ctx context.Context) ([]byte, error) {
	if raw := os.Getenv("AIRIM_BOT_MASTER_KEY"); raw != "" {
		key, err := hex.DecodeString(raw)
		if err != nil || len(key) != 32 {
			return nil, fmt.Errorf("AIRIM_BOT_MASTER_KEY requires 32 hex-encoded bytes")
		}
		return key, nil
	}
	kv := meta.NewClient(os.Getenv("AIRIM_METAKV_ADDR"))
	const key = "bot/private/identity-key-v1"
	for {
		v, err := kv.Get(ctx, &metapb.GetRequest{Key: key})
		if err != nil {
			return nil, err
		}
		if v.Exists {
			if len(v.Value) != 32 {
				return nil, fmt.Errorf("invalid bot key")
			}
			return v.Value, nil
		}
		if v.Version != 0 {
			return nil, fmt.Errorf("missing bot identity key")
		}
		b := make([]byte, 32)
		rand.Read(b)
		res, err := kv.Put(ctx, &metapb.PutRequest{Key: key, Value: b, Version: proto.Uint64(1)})
		if err != nil {
			return nil, err
		}
		if !res.Conflict {
			return b, nil
		}
	}
}

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func random(prefix string) string {
	var b [16]byte
	rand.Read(b[:])
	return prefix + hex.EncodeToString(b[:])
}

func digest(value string) string { return fmt.Sprintf("%x", sha256.Sum256([]byte(value))) }
func (s *Server) scoped(prefix string, merchant int64, key string) string {
	mac := hmac.New(sha256.New, s.master)
	fmt.Fprintf(mac, "%s/%d/%s", prefix, merchant, key)
	return prefix + hex.EncodeToString(mac.Sum(nil)[:16])
}

func (s *Server) signingKey(b *model.Bot) string {
	return s.scoped("wh_", b.MerchantId, b.Id+"/"+b.TokenHash)
}

func (s *Server) identity(ctx context.Context, session string) (int64, error) {
	v, err := s.users.Identity(ctx, session)
	return v.GetUserId(), err
}

func reject(code pb.ErrorCode, message string) error {
	return &rpc.RemoteError{Source: ServiceName, Code: int32(code), Message: message}
}

func invalid(msg string) error { return reject(pb.ErrorCode_BOT_INVALID_ARGUMENT, msg) }
func forbidden() error         { return reject(pb.ErrorCode_BOT_FORBIDDEN, "operation not permitted") }
func unauthorized() error {
	return reject(pb.ErrorCode_BOT_UNAUTHENTICATED, "invalid or expired credential")
}

func unavailable() error {
	return reject(pb.ErrorCode_BOT_UNAVAILABLE, "bot or installation unavailable")
}

func conflict() error {
	return reject(pb.ErrorCode_BOT_CONFLICT, "operation conflicts with current state")
}

func notFound() error { return reject(pb.ErrorCode_BOT_NOT_FOUND, "not found") }
func isCaller(ctx context.Context, name string) bool {
	return rpc.HeadersFromContext(ctx).FromService == name
}

// MQ delivery uses its own acknowledgment protocol, distinct from the business RPC status.
func rpcResult[T any](ctx context.Context, v *T, err error) (*T, error) {
	if err == nil {
		return v, nil
	}
	remote := rpc.PublicError(ctx, ServiceName, err)
	result := new(T)
	switch r := any(result).(type) {
	case *mqpb.DeliveryResponse:
		r.Status = &mqpb.Status{Source: ServiceName, Code: int32(mqpb.ErrorCode_MQ_BUSY), Message: "cannot commit delivery"}
		r.Retryable = true
	case interface{ SetStatus(*pb.Status) }:
		r.SetStatus(remote.Status())
	default:
		return nil, err
	}
	return result, nil
}

func nowMS() int64 { return time.Now().UnixMilli() }
