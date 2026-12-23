package contact

import (
	"context"
	"strconv"

	db "github.com/nyan233/airim/infra/database"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/contact/client/model"
	"github.com/nyan233/airim/service/contact/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"google.golang.org/protobuf/proto"
)

func (s *Server) deferHint(ctx context.Context, row *model.Outbox) error {
	_, err := s.db.Insert(ctx, row)
	return err
}

func (s *Server) StartDelivery(ctx context.Context) {
	go s.notifications.Run(ctx, func(ctx context.Context) ([]model.Outbox, error) {
		var rows []model.Outbox
		limit := uint32(64)
		err := s.db.Select(ctx, &rows, db.Query{Order: []db.Order{{Column: "due_at_ms"}, {Column: "id"}}, Limit: &limit})
		return rows, err
	}, func(ctx context.Context, row *model.Outbox) error {
		_, err := s.db.Delete(ctx, row, eq("id", row.Id))
		return err
	})
}

func notificationEvent(row model.Outbox) (*mqpb.Message, error) {
	n, err := contactNotification(row)
	if err != nil {
		return nil, err
	}
	return &mqpb.Message{EventId: n.EventId, EventType: n.EventType, PartitionKey: strconv.FormatInt(row.UserId, 10), Payload: n.Payload}, nil
}

func (s *Server) HandleNotification(ctx context.Context, req *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
	m, err := s.notifications.Message(ctx, req)
	if err != nil {
		return nil, err
	}
	id, err := strconv.ParseInt(m.PartitionKey, 10, 64)
	var hint interface {
		proto.Message
		GetPeerId() int64
	}
	switch m.EventType {
	case "contact.changed":
		hint = &pb.NotificationHint{}
	case "contact.accepted":
		hint = &pb.ContactAcceptedHint{}
	default:
		return nil, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "invalid contact notification type")
	}
	if err != nil || id <= 0 || proto.Unmarshal(m.Payload, hint) != nil || hint.GetPeerId() <= 0 {
		return nil, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "invalid contact notification")
	}
	n := &mqttpb.Notification{EventId: m.EventId, EventType: m.EventType, SchemaVersion: m.SchemaVersion, Payload: m.Payload}
	err = user.PublishHint(ctx, s.mqtt, s.users, id, n)

	out := &mqpb.DeliveryResponse{Status: &pb.Status{Source: ServiceName}}
	if err != nil {
		out.Retryable = true
		out.Status.Code = int32(pb.ErrorCode_CONTACT_PUSH_RETRY)
		out.Status.Message = "notification could not be scheduled"
	}
	return out, nil
}

func contactNotification(hint model.Outbox) (*mqttpb.Notification, error) {
	kind := hint.EventType
	if kind == "" {
		kind = "contact.changed"
	}
	var body proto.Message = &pb.NotificationHint{PeerId: hint.PeerId}
	if kind == "contact.accepted" {
		body = &pb.ContactAcceptedHint{PeerId: hint.PeerId, ApplicationVersion: hint.ApplicationVersion, AcceptedAtMs: hint.AcceptedAtMs}
	}
	payload, err := proto.Marshal(body)
	if err != nil {
		return nil, err
	}
	return &mqttpb.Notification{EventId: hint.Id, EventType: kind, SchemaVersion: 1, Payload: payload}, nil
}
