package syspush

import (
	"context"
	"crypto/sha256"
	"encoding/binary"
	"fmt"
	"log/slog"
	"regexp"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	mq "github.com/nyan233/airim/infra/service/mq/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	"github.com/nyan233/airim/service/syspush/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

var eventID = regexp.MustCompile("^sp-[0-9a-f]{64}$")

func outcome(code pb.ErrorCode, reason string) (*mq.DeliveryResponse, error) {
	return &mq.DeliveryResponse{Status: &mq.Status{Source: ServiceName, Code: int32(code), Message: reason}, Retryable: code == pb.ErrorCode_SYSPUSH_RETRY}, nil
}

func decode(m *mq.Message, now time.Time) *pb.Push {
	p := new(pb.Push)
	if m.GetTopic() != push.Topic || m.SchemaVersion != 1 || !eventID.MatchString(m.EventId) || len(m.Payload) > 2048 ||
		proto.Unmarshal(m.Payload, p) != nil || len(p.ProtoReflect().GetUnknown()) != 0 || !push.Valid(m.EventType, p) ||
		m.CreatedAtMs <= 0 || m.CreatedAtMs > now.Add(30*time.Second).UnixMilli() || p.ExpiresAtMs != m.CreatedAtMs+push.Lifetime.Milliseconds() {
		return nil
	}
	h := sha256.Sum256([]byte(p.BindingRef))
	if m.PartitionKey != fmt.Sprintf("%x", h[:16]) || m.Hash != binary.BigEndian.Uint64(h[:]) {
		return nil
	}
	return p
}

func (s *Server) HandlePush(ctx context.Context, req *mq.DeliveryRequest) (*mq.DeliveryResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "mq" || req.GetSubscriptionId() != push.Subscription {
		return outcome(pb.ErrorCode_SYSPUSH_INVALID_EVENT, "untrusted push source")
	}
	m := req.Message
	p := decode(m, s.now())
	if p == nil {
		return outcome(pb.ErrorCode_SYSPUSH_INVALID_EVENT, "invalid push envelope")
	}
	var result string
	defer func() {
		slog.InfoContext(ctx, "push delivery", "event_id", m.EventId, "kind", m.EventType, "outcome", result)
	}()
	if s.sender == nil || p.ExpiresAtMs <= s.now().UnixMilli() {
		result = "expired_or_disabled"
		return outcome(0, result)
	}
	binding := &userpb.PushBindingRequest{BindingRef: p.BindingRef}
	target, err := s.users.ResolvePushEndpoint(ctx, binding)
	if err != nil {
		result = "resolution_failed"
		return outcome(pb.ErrorCode_SYSPUSH_RETRY, result)
	}
	if target.GetFid() == "" {
		result = "inactive"
		return outcome(0, result)
	}
	result = s.sender.send(ctx, m, p, target, s.now)
	switch result {
	case "unregistered":
		if _, err = s.users.InvalidatePushEndpoint(ctx, binding); err != nil {
			slog.WarnContext(ctx, "could not invalidate expired push binding", "event_id", m.EventId)
		}
	case "retry", "before_send":
		if s.now().Add(retryInterval).UnixMilli() < p.ExpiresAtMs {
			return outcome(pb.ErrorCode_SYSPUSH_RETRY, result)
		}
		result = "retry_exceeds_deadline"
	case "unknown":
		slog.WarnContext(ctx, "FCM result unknown, verify before replay", "event_id", m.EventId)
		return outcome(pb.ErrorCode_SYSPUSH_UNKNOWN, result)
	}
	return outcome(0, result)
}
