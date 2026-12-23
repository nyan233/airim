package user

import (
	"context"
	"crypto/rand"
	"fmt"
	"strconv"

	db "github.com/nyan233/airim/infra/database"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/user/client"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

// Neither endpoint sees the other account, the block direction or the action.
func policyHints(owner, peer, now int64) ([]model.PolicyOutbox, error) {
	var hints []model.PolicyOutbox
	for _, id := range []int64{owner, peer} {
		var nonce [16]byte
		if _, err := rand.Read(nonce[:]); err != nil {
			return nil, err
		}
		hints = append(hints, model.PolicyOutbox{EventId: fmt.Sprintf("policy-%x", nonce), UserId: id, DueAtMs: now})
	}
	return hints, nil
}

func policyEvent(row model.PolicyOutbox) (*mqpb.Message, error) {
	return &mqpb.Message{EventId: row.EventId, EventType: "timeline.invalidated", PartitionKey: strconv.FormatInt(row.UserId, 10)}, nil
}

func (s *Server) deferPolicyHint(ctx context.Context, row *model.PolicyOutbox) error {
	_, err := s.orm.Insert(ctx, row)
	return err
}

func (s *Server) StartPolicyDelivery(ctx context.Context) {
	go s.notifications.Run(ctx, func(ctx context.Context) ([]model.PolicyOutbox, error) {
		var rows []model.PolicyOutbox
		limit := uint32(64)
		err := s.orm.Select(ctx, &rows, db.Query{Order: []db.Order{{Column: "due_at_ms"}, {Column: "event_id"}}, Limit: &limit})
		return rows, err
	}, func(ctx context.Context, row *model.PolicyOutbox) error {
		_, err := s.orm.Delete(ctx, row, equals("event_id", row.EventId))
		return err
	})
}

func (s *Server) HandleNotification(ctx context.Context, req *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
	m, err := s.notifications.Message(ctx, req)
	if err != nil {
		return nil, err
	}
	id, err := strconv.ParseInt(m.PartitionKey, 10, 64)
	if err != nil || id <= 0 || m.EventType != "timeline.invalidated" || len(m.Payload) != 0 {
		return nil, reject(pb.ErrorCode_USER_INVALID_ARGUMENT, "invalid policy notification")
	}
	out := &mqpb.DeliveryResponse{Status: &pb.Status{Source: ServiceName}}
	hint := &mqttpb.Notification{EventId: m.EventId, EventType: m.EventType, SchemaVersion: m.SchemaVersion}
	if err := client.PublishHint(ctx, s.mqtt, s, id, hint); err != nil {
		out.Retryable = true
		out.Status.Code = int32(pb.ErrorCode_USER_PUSH_RETRY)
		out.Status.Message = "notification could not be scheduled"
	}
	return out, nil
}
