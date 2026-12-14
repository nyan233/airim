package timeline

import (
	"context"
	"log/slog"
	"time"

	db "github.com/nyan233/airim/infra/service/database/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/timeline/client/model"
	"github.com/nyan233/airim/service/timeline/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"google.golang.org/protobuf/proto"
)

func (q *query) queue(kind string, recipient, author int64, post, notification string) error {
	id, err := randomID()
	if err != nil {
		return err
	}
	_, err = q.tx.Insert(q.ctx, &model.Outbox{EventId: id, EventType: kind, RecipientId: recipient, AuthorId: author, PostId: post, NotificationId: notification, DueAtMs: q.at})
	return err
}

func (s *Server) StartDelivery(ctx context.Context) {
	go func() {
		ticker := time.NewTicker(500 * time.Millisecond)
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				s.deliverBatch(ctx)
			}
		}
	}()
}

func (s *Server) deliverBatch(ctx context.Context) {
	size := uint32(32)
	var rows []model.Outbox
	err := s.db.Select(ctx, &rows, db.Query{Where: []db.Where{{Column: "due_at_ms", Comparison: db.LessOrEqual, Value: s.now().UnixMilli()}}, Order: []db.Order{{Column: "due_at_ms"}}, Limit: &size})
	if err != nil {
		slog.WarnContext(ctx, "load timeline events", "error", err)
		return
	}
	for _, row := range rows {
		if ctx.Err() != nil {
			return
		}
		attempt, cancel := context.WithTimeout(ctx, 30*time.Second)
		err = s.deliver(attempt, row)
		cancel()
		if err != nil {
			slog.WarnContext(ctx, "deliver timeline event", "error", err)
			_, err = s.db.Update(ctx, &row, db.Set{"due_at_ms": s.now().Add(5 * time.Second).UnixMilli()}, eq("event_id", row.EventId))
		} else {
			_, err = s.db.Delete(ctx, &row, eq("event_id", row.EventId))
		}
		if err != nil {
			slog.WarnContext(ctx, "update timeline outbox", "error", err)
		}
	}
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
		return user.PublishHint(ctx, s.mqtt, s.users, id, hint)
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
