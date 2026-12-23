package timeline

import (
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"os"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	contact "github.com/nyan233/airim/service/contact/client"
	media "github.com/nyan233/airim/service/media/client"
	"github.com/nyan233/airim/service/timeline/client/model"
	"github.com/nyan233/airim/service/timeline/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"google.golang.org/protobuf/proto"
)

type Server struct {
	notifications *mq.Notifications[model.Outbox]
	db            *db.ORM
	users         *user.Client
	contacts      *contact.Client
	media         *media.Client
	mqtt          *mqtt.Client
	cursors       cipher.AEAD
	now           func() time.Time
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
	s := &Server{notifications: mq.NewNotifications(mq.NewClient(os.Getenv("AIRIM_MQ_ADDR")), ServiceName, notificationEvent), db: orm, now: time.Now,
		users: user.NewClient(os.Getenv("AIRIM_USER_ADDR")), contacts: contact.NewClient(os.Getenv("AIRIM_CONTACT_ADDR")),
		media: media.NewClient(os.Getenv("AIRIM_MEDIA_ADDR")), mqtt: mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR"))}
	if err := s.db.Migrate(ctx, schema...); err != nil {
		return nil, err
	}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		clock, err := db.First[model.Clock](ctx, tx, eq("record_key", "feed"))
		if err != nil {
			return err
		}
		if clock == nil {
			clock = &model.Clock{RecordKey: "feed", Secret: make([]byte, 32)}
			if _, err = rand.Read(clock.Secret); err != nil {
				return err
			}
			if _, err = tx.Insert(ctx, clock); err != nil {
				return err
			}
		}
		s.cursors, err = cursorCipher(clock.Secret)
		return err
	})
	if err != nil {
		return nil, err
	}
	return s, nil
}

func (s *Server) Close() { _ = s.db.Close() }

func cursorCipher(key []byte) (cipher.AEAD, error) {
	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}
	return cipher.NewGCMWithRandomNonce(block)
}

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}
func invalid(msg string) error { return reject(pb.ErrorCode_TIMELINE_INVALID_ARGUMENT, msg) }
func unavailable() error       { return reject(pb.ErrorCode_TIMELINE_POST_UNAVAILABLE, "post unavailable") }
func forbidden() error         { return reject(pb.ErrorCode_TIMELINE_FORBIDDEN, "operation not allowed") }
func versionConflict() error {
	return reject(pb.ErrorCode_TIMELINE_VERSION_CONFLICT, "settings changed, reload and confirm")
}
func randomID() (string, error) {
	var id [16]byte
	_, err := rand.Read(id[:])
	return hex.EncodeToString(id[:]), err
}
func pageSize(limit uint32) (int, error) {
	if limit > 50 {
		return 0, invalid("limit must not exceed 50")
	}
	if limit == 0 {
		return 20, nil
	}
	return int(limit), nil
}

type sessionRequest interface{ GetSessionToken() string }
type mutation interface {
	sessionRequest
	proto.Message
	GetRequestId() string
}

func (s *Server) identity(ctx context.Context, req sessionRequest) (int64, error) {
	session, err := s.users.Identity(ctx, req.GetSessionToken())
	if err != nil {
		return 0, err
	}
	if session.GetUserId() <= 0 {
		return 0, forbidden()
	}
	return session.UserId, nil
}

func (s *Server) read(ctx context.Context, req sessionRequest, fn func(*query) error) error {
	id, err := s.identity(ctx, req)
	if err != nil {
		return err
	}
	return s.db.Transact(ctx, true, func(tx *db.Tx) error { return fn(s.query(ctx, tx, id)) })
}

// Only publish hints from the committed attempt. A replay returns its saved result.
// Don't fingerprint the session: another device may retry the same operation.
func (s *Server) write(ctx context.Context, req mutation, result proto.Message, fn func(*query) error) error {
	actor, err := s.identity(ctx, req)
	if err != nil {
		return err
	}
	if strings.TrimSpace(req.GetRequestId()) == "" || len(req.GetRequestId()) > 128 {
		return invalid("request_id required (max 128 bytes)")
	}
	body := proto.Clone(req)
	m := body.ProtoReflect()
	m.Clear(m.Descriptor().Fields().ByName("session_token"))
	data, err := proto.MarshalOptions{Deterministic: true}.Marshal(body)
	if err != nil {
		return err
	}
	key := fmt.Sprintf("%d:%s:%s", actor, m.Descriptor().Name(), req.GetRequestId())
	fp := fmt.Sprintf("%x", sha256.Sum256(data))
	var hints []model.Outbox
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		hints = nil
		proto.Reset(result)
		op, err := db.First[model.Operation](ctx, tx, eq("record_key", key))
		if err != nil {
			return err
		}
		q := s.query(ctx, tx, actor)
		if op != nil {
			if op.Fingerprint != fp {
				return reject(pb.ErrorCode_TIMELINE_IDEMPOTENCY_CONFLICT, "request_id already used for different parameters")
			}
			// A receipt cannot restore revoked content or bypass a later access change.
			if _, ok := result.(*pb.InteractionResponse); ok {
				if _, _, err := q.requirePost(req.(interface{ GetPostId() string }).GetPostId()); err != nil {
					return err
				}
			}
			return proto.Unmarshal(op.Result, result)
		}
		if err := fn(q); err != nil {
			return err
		}
		if err := q.flush(); err != nil {
			return err
		}
		raw, err := proto.Marshal(result)
		if err != nil {
			return err
		}
		_, err = tx.Insert(ctx, &model.Operation{RecordKey: key, Fingerprint: fp, Result: raw})
		hints = q.hints
		return err
	})
	if err == nil {
		s.notifications.Send(ctx, hints, s.deferHint)
	}
	return err
}
