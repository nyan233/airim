package timeline

import (
	"context"
	"log/slog"
	"strconv"

	db "github.com/nyan233/airim/infra/database"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/timeline/client/model"
	"github.com/nyan233/airim/service/timeline/client/pb"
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
		err := s.db.Select(ctx, &rows, db.Query{Order: []db.Order{{Column: "due_at_ms"}, {Column: "event_id"}}, Limit: &limit})
		return rows, err
	}, func(ctx context.Context, row *model.Outbox) error {
		_, err := s.db.Delete(ctx, row, eq("event_id", row.EventId))
		return err
	})
}

func (q *query) queue(kind string, recipient, author int64, post, notification string) error {
	id, err := randomID()
	if err != nil {
		return err
	}
	q.hints = append(q.hints, model.Outbox{EventId: id, EventType: kind, RecipientId: recipient, AuthorId: author, PostId: post, NotificationId: notification, DueAtMs: q.at})
	return nil
}

// The broker receives references only. Resolve the audience and recheck
// visibility at delivery time, including after a retry.
func notificationEvent(row model.Outbox) (*mqpb.Message, error) {
	data, err := proto.Marshal(&pb.ModelOutbox{RecipientId: row.RecipientId, AuthorId: row.AuthorId, PostId: row.PostId, NotificationId: row.NotificationId})
	if err != nil {
		return nil, err
	}
	return &mqpb.Message{EventId: row.EventId, EventType: row.EventType, PartitionKey: strconv.FormatInt(row.AuthorId, 10), Payload: data}, nil
}

func (s *Server) HandleNotification(ctx context.Context, req *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
	m, err := s.notifications.Message(ctx, req)
	if err != nil {
		return nil, err
	}
	row, err := decodeNotification(m)
	if err != nil {
		return nil, err
	}
	err = s.deliver(ctx, *row)

	out := &mqpb.DeliveryResponse{Status: &pb.Status{Source: ServiceName}}
	if err != nil {
		out.Retryable = true
		out.Status.Code = int32(pb.ErrorCode_TIMELINE_PUSH_RETRY)
		out.Status.Message = "notification could not be scheduled"
	}
	return out, nil
}

func decodeNotification(m *mqpb.Message) (*model.Outbox, error) {
	var ref pb.ModelOutbox
	if proto.Unmarshal(m.Payload, &ref) != nil || ref.AuthorId <= 0 || ref.RecipientId < 0 || m.PartitionKey != strconv.FormatInt(ref.AuthorId, 10) {
		return nil, invalid("invalid timeline notification")
	}
	var valid bool
	switch m.EventType {
	case "timeline.feed.changed":
		valid = ref.PostId != "" && ref.RecipientId == 0 && ref.NotificationId == ""
	case "timeline.invalidated":
		valid = ref.NotificationId == ""
	case "timeline.settings.changed", "timeline.notifications.changed":
		valid = ref.RecipientId == ref.AuthorId && ref.NotificationId == ""
	case like, comment:
		valid = ref.RecipientId == ref.AuthorId && ref.NotificationId != ""
	}
	if !valid {
		return nil, invalid("invalid timeline event type or references")
	}
	return &model.Outbox{EventId: m.EventId, EventType: m.EventType, AuthorId: ref.AuthorId, RecipientId: ref.RecipientId, PostId: ref.PostId, NotificationId: ref.NotificationId}, nil
}

func (s *Server) deliver(ctx context.Context, row model.Outbox) error {
	payload, err := proto.Marshal(&pb.NotificationHint{NotificationId: row.NotificationId})
	if err != nil {
		return err
	}
	hint := &mqttpb.Notification{EventId: row.EventId, EventType: row.EventType, SchemaVersion: 1, Payload: payload}
	send := func(id int64) error {
		if row.NotificationId != "" || row.EventType == "timeline.feed.changed" {
			var ok bool
			err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
				q := s.query(ctx, tx, id)
				if row.NotificationId != "" {
					_, valid, err := q.notification(row.NotificationId)
					ok = valid
					return err
				}
				p, err := q.post(row.PostId)
				if err != nil {
					return err
				}
				ok, _, err = q.visible(p)
				return err
			})
			if err != nil || !ok {
				return err
			}
		}
		// This is only a refresh hint. Sync repairs a missed notification.
		if err := user.PublishHint(ctx, s.mqtt, s.users, id, hint); err != nil {
			slog.DebugContext(ctx, "timeline MQTT hint skipped", "kind", row.EventType)
		}
		return nil
	}
	if row.RecipientId != 0 {
		return send(row.RecipientId)
	}
	if err := send(row.AuthorId); err != nil {
		return err
	}
	return s.eachFriendPage(ctx, row.AuthorId, func(friends []*contactpb.Friend) error {
		for _, f := range friends {
			if err := send(f.PeerId); err != nil {
				return err
			}
		}
		return nil
	})
}
