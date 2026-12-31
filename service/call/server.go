package call

import (
	"context"
	"errors"
	"os"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/service/call/client/pb"
	contact "github.com/nyan233/airim/service/contact/client"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	message "github.com/nyan233/airim/service/message/client"
	mp "github.com/nyan233/airim/service/message/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"github.com/valkey-io/valkey-go"
)

type Server struct {
	voice      *voiceService
	kv         valkey.Client
	now        func() time.Time
	allowed    func(context.Context, int64, int64) error
	publish    func(context.Context, []user.Hint) []error
	record     func(context.Context, *mp.RecordCallRequest) (*mp.MessageResponse, error)
	stun, turn []string
	secret     string
	relay      *relayControl
	stats      callMetrics
}

func NewFromEnv(ctx context.Context) (*Server, error) {
	if err := rpc.CheckIdentityKey(); err != nil {
		return nil, err
	}
	s := &Server{now: time.Now, secret: os.Getenv("AIRIM_TURN_SECRET")}
	if path := os.Getenv("AIRIM_TURN_SECRET_FILE"); path != "" {
		data, err := os.ReadFile(path)
		if err != nil {
			return nil, err
		}
		s.secret = strings.TrimSpace(string(data))
	}
	for raw := range strings.SplitSeq(os.Getenv("AIRIM_ICE_URLS"), ",") {
		u := strings.TrimSpace(raw)
		switch {
		case u == "":
			continue
		case strings.HasPrefix(u, "stun:"):
			s.stun = append(s.stun, u)
		case strings.HasPrefix(u, "turn:") || strings.HasPrefix(u, "turns:"):
			if len(s.secret) < 32 {
				return nil, errors.New("configure a shared AIRIM_TURN_SECRET of at least 32 bytes")
			}
			// Only advertise TURN over UDP. Do not silently downgrade a TLS URL.
			if strings.HasPrefix(u, "turn:") && (!strings.Contains(u, "?") || strings.HasSuffix(u, "?transport=udp")) {
				if !strings.Contains(u, "?") {
					u += "?transport=udp"
				}
				s.turn = append(s.turn, u)
			}
		default:
			return nil, errors.New("invalid AIRIM_ICE_URLS")
		}
	}
	addr := os.Getenv("AIRIM_CALL_VALKEY_ADDR")
	if addr == "" {
		addr = "call-valkey:6379"
	}
	kv, err := valkey.NewClient(valkey.ClientOption{InitAddress: []string{addr}, Password: os.Getenv("AIRIM_CALL_VALKEY_PASSWORD"), DisableCache: true})
	if err != nil {
		return nil, err
	}
	if err = kv.Do(ctx, kv.B().Ping().Build()).Error(); err != nil {
		kv.Close()
		return nil, err
	}
	s.kv = kv
	users := user.NewClient(os.Getenv("AIRIM_USER_ADDR"))
	contacts := contact.NewClient(os.Getenv("AIRIM_CONTACT_ADDR"))
	broker := mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR"))
	s.record = message.NewClient(os.Getenv("AIRIM_MESSAGE_ADDR")).RecordCall
	s.publish = func(ctx context.Context, h []user.Hint) []error { return user.PublishHints(ctx, broker, users, h) }
	s.allowed = func(ctx context.Context, a, b int64) error {
		rel, err := contacts.CheckRelationship(ctx, &contactpb.RelationshipRequest{UserId: a, PeerId: b})
		if err != nil {
			return err
		}
		if !rel.GetAccepted() {
			return forbidden()
		}
		p, err := users.GetChatPolicy(ctx, &userpb.ChatPolicyRequest{UserId: a, PeerId: b})
		if err != nil {
			return err
		}
		if p.GetBlocked() {
			return forbidden()
		}
		return nil
	}
	s.relay, err = openRelayControl(ctx)
	if err != nil {
		kv.Close()
		return nil, err
	}
	if err = s.openVoice(); err != nil {
		kv.Close()
		return nil, err
	}
	s.registerMetrics(ctx)
	return s, nil
}
func (s *Server) Close() {
	if s.voice != nil && s.voice.listener != nil {
		_ = s.voice.listener.Close()
	}
	s.kv.Close()
}

func failure(code pb.ErrorCode, msg string) error {
	return &rpc.RemoteError{Source: ServiceName, Code: int32(code), Message: msg}
}
func forbidden() error { return failure(pb.ErrorCode_CALL_FORBIDDEN, "call unavailable") }
func invalid() error   { return failure(pb.ErrorCode_CALL_INVALID_ARGUMENT, "invalid call request") }
func conflict() error  { return failure(pb.ErrorCode_CALL_CONFLICT, "call state changed") }
func rpcResult[T any, P interface {
	*T
	SetStatus(*pb.Status)
}](ctx context.Context, r P, err error) (P, error) {
	if err != nil {
		r = new(T)
		r.SetStatus(rpc.PublicError(ctx, ServiceName, err).Status())
		return r, nil
	}
	return r, nil
}

type actor struct {
	uid    int64
	device string
}

func identity(ctx context.Context) (actor, error) {
	id, ok := rpc.IdentityFromContext(ctx)
	u, valid := user.UserID(id)
	if !ok || !valid || id.DeviceID == "" {
		return actor{}, forbidden()
	}
	return actor{u, id.DeviceID}, nil
}
