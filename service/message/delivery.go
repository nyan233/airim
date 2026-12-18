package message

import (
	"context"
	"fmt"
	"log/slog"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/service/database/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"google.golang.org/protobuf/proto"
)

func (t conversationTarget) notifyMessage(ctx context.Context, tx *db.Tx, hints *directHints, c *stream, msgID int64, event string, now int64) error {
	if t.group != "" {
		id := fmt.Sprintf("%s-m%d-%s", t.group, msgID, event)
		_, err := tx.Insert(ctx, &model.GroupHint{Id: id, GroupId: t.group, MsgId: msgID, EventType: event, DueAtMs: now})
		return err
	}
	prefix := fmt.Sprintf("c%d-m%d-%s", c.id, msgID, event)
	low, high := min(t.owner, t.peer), max(t.owner, t.peer)
	*hints = append(*hints,
		directHint{eventID: prefix + "-low", userID: low, peerID: high, msgID: msgID, kind: event},
		directHint{eventID: prefix + "-high", userID: high, peerID: low, msgID: msgID, kind: event},
	)
	return nil
}

// StartDelivery starts the private push workers and independent group and bot loops.
func (s *Server) StartDelivery(ctx context.Context) {
	s.direct.start(ctx, s.deliver)
	go s.deliverGroupLoop(ctx)
	go s.scanStreams(ctx)
	go s.publishBotEvents(ctx)
}

func (s *Server) deliver(ctx context.Context, hint directHint) error {
	if hint.kind == "message.peer_read" {
		share, err := s.receiptsAllowed(ctx, hint.userID, hint.peerID)
		if err != nil || !share {
			return err
		}
	}
	notice := &pb.NotificationHint{PeerId: hint.peerID, MsgId: hint.msgID}
	if hint.kind == blockWritten {
		notice.BlockId = proto.Int64(hint.blockID)
	}
	payload, err := proto.Marshal(notice)
	if err != nil {
		return err
	}
	notification := &mqttpb.Notification{EventId: hint.eventID, EventType: hint.kind, SchemaVersion: 1, Payload: payload}
	return s.publishHint(ctx, hint.userID, notification)
}

func (s *Server) publishHint(ctx context.Context, userID int64, notification *mqttpb.Notification) error {
	// Storage keys are colon-delimited. MQTT event identifiers allow only name characters.
	if notification.EventType == blockWritten {
		notification.EventId = strings.ReplaceAll(notification.EventId, ":", "-")
	}
	return user.PublishHint(ctx, s.mqtt, s.users, userID, notification)
}

func (s *Server) deliverGroupLoop(ctx context.Context) {
	ticker := time.NewTicker(350 * time.Millisecond)
	defer ticker.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
			s.deliverGroupBatch(ctx)
		}
	}
}

func (s *Server) deliverGroupBatch(ctx context.Context) {
	var pending []model.GroupHint
	n := uint32(8)
	now := time.Now().UnixMilli()
	if err := s.db.Select(ctx, &pending, db.Query{Where: []db.Where{rangeWhere("due_at_ms", db.LessOrEqual, now)},
		Order: []db.Order{{Column: "due_at_ms"}}, Limit: &n}); err != nil {
		slog.WarnContext(ctx, "read group outbox", "error", err)
		return
	}
	for _, hint := range pending {
		if ctx.Err() != nil {
			return
		}
		attempt, cancel := context.WithTimeout(ctx, 5*time.Second)
		next, err := s.deliverGroupPage(attempt, hint)
		cancel()
		where := eq("id", hint.Id)
		if err != nil {
			slog.WarnContext(ctx, "publish group hint", "event_id", hint.Id, "error", err)
			_, err = s.db.Update(ctx, &hint, db.Set{"due_at_ms": time.Now().Add(5 * time.Second).UnixMilli()}, where)
		} else if next == 0 {
			_, err = s.db.Delete(ctx, &hint, where)
		} else {
			_, err = s.db.Update(ctx, &hint, db.Set{"due_at_ms": time.Now().UnixMilli(), "after_user_id": next},
				where, eq("after_user_id", hint.AfterUserId))
		}
		if err != nil {
			slog.WarnContext(ctx, "update group outbox", "event_id", hint.Id, "error", err)
		}
	}
}

func (s *Server) deliverGroupPage(ctx context.Context, hint model.GroupHint) (int64, error) {
	page, err := s.groups.ListDeliveryMembers(ctx, &grouppb.DeliveryRequest{GroupId: hint.GroupId, AfterUserId: hint.AfterUserId, Limit: 8})
	if err != nil {
		return 0, err
	}
	notice := &pb.NotificationHint{GroupId: hint.GroupId, MsgId: hint.MsgId}
	if hint.EventType == blockWritten {
		notice.BlockId = proto.Int64(hint.BlockId)
	}
	data, err := proto.Marshal(notice)
	if err != nil {
		return 0, err
	}
	n := &mqttpb.Notification{EventId: hint.Id, EventType: hint.EventType, SchemaVersion: 1, Payload: data}
	for _, target := range page.UserIds {
		if err := s.publishHint(ctx, target, n); err != nil {
			return 0, err
		}
	}
	return page.NextUserId, nil
}
