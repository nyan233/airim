package contact

import (
	"context"
	"errors"
	"strconv"

	db "github.com/nyan233/airim/infra/database"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/contact/client/model"
	"github.com/nyan233/airim/service/contact/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	pushpb "github.com/nyan233/airim/service/syspush/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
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
	case "contact.changed", push.Friend:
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
	job := user.Hint{UserID: id, Notification: n}
	var offline []*userpb.PushCandidate
	if m.EventType == push.Friend {
		h := hint.(*pb.NotificationHint)
		if h.ApplicationVersion <= 0 || h.AppliedAtMs <= 0 || h.PeerId == id {
			return nil, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "invalid incoming request")
		}
		n.EventType = "contact.changed"
		if push.Enabled() && h.AppliedAtMs+push.Lifetime.Milliseconds() > s.now().UnixMilli() {
			job.Report = func(device string, online bool) {
				if !online {
					offline = append(offline, &userpb.PushCandidate{UserId: id, DeviceId: device, PeerId: h.PeerId, CreatedAtMs: h.AppliedAtMs})
				}
			}
		}
	}
	err = user.PublishHints(ctx, s.mqtt, s.users, []user.Hint{job})[0]
	if len(offline) > 0 {
		err = errors.Join(err, s.fallbackRequest(ctx, m.EventId, hint.(*pb.NotificationHint), offline))
	}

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
	if kind == push.Friend {
		body = &pb.NotificationHint{PeerId: hint.PeerId, ApplicationVersion: hint.ApplicationVersion, AppliedAtMs: hint.DueAtMs}
	}
	if kind == "contact.accepted" {
		body = &pb.ContactAcceptedHint{PeerId: hint.PeerId, ApplicationVersion: hint.ApplicationVersion, AcceptedAtMs: hint.AcceptedAtMs}
	}
	payload, err := proto.Marshal(body)
	if err != nil {
		return nil, err
	}
	return &mqttpb.Notification{EventId: hint.Id, EventType: kind, SchemaVersion: 1, Payload: payload}, nil
}

func pendingRequest(row *model.Pair, h *pb.NotificationHint, now int64) bool {
	return row != nil && row.State == pending && row.RequestedBy == h.PeerId && row.ApplicationVersion == h.ApplicationVersion && row.AppliedAtMs == h.AppliedAtMs && row.ExpiresAtMs > now && h.AppliedAtMs+push.Lifetime.Milliseconds() > now
}

func (s *Server) fallbackRequest(ctx context.Context, id string, h *pb.NotificationHint, offline []*userpb.PushCandidate) error {
	row, err := db.First[model.Pair](ctx, s.db, eq("record_key", pairKey(offline[0].UserId, h.PeerId)))
	if err != nil || !pendingRequest(row, h, s.now().UnixMilli()) {
		return err
	}
	for len(offline) > 0 {
		n := min(len(offline), 100)
		policy, err := s.users.BatchPushTargets(ctx, &userpb.PushTargetsRequest{Candidates: offline[:n]})
		if err != nil {
			return err
		}
		if len(policy.GetTargets()) != n {
			return errors.New("incomplete friend push policy")
		}
		var events []*mqpb.Message
		for _, t := range policy.Targets {
			if t.GetBindingRef() == "" {
				continue
			}
			m, err := push.NewEvent(push.Friend, id, h.AppliedAtMs, &pushpb.Push{BindingRef: t.BindingRef})
			if err != nil {
				return err
			}
			events = append(events, m)
		}
		if len(events) > 0 {
			if _, err = mq.PublishConfirmed(ctx, s.pushBus, events); err != nil {
				return err
			}
		}
		offline = offline[n:]
	}
	return nil
}
