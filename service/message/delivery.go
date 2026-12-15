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
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func enqueue(ctx context.Context, tx *db.Tx, id string, owner, peer, messageID int64, event string, now int64) error {
	_, err := tx.Insert(ctx, &model.Outbox{Id: id, UserId: owner, PeerId: peer, MsgId: messageID, EventType: event, DueAtMs: now})
	return err
}

func (t conversationTarget) enqueueMessage(ctx context.Context, tx *db.Tx, c *stream, msgID int64, event string, now int64) error {
	if t.group != "" {
		id := fmt.Sprintf("%s-m%d-%s", t.group, msgID, event)
		_, err := tx.Insert(ctx, &model.GroupHint{Id: id, GroupId: t.group, MsgId: msgID, EventType: event, DueAtMs: now})
		return err
	}
	prefix := fmt.Sprintf("c%d-m%d-%s", c.id, msgID, event)
	low, high := min(t.owner, t.peer), max(t.owner, t.peer)
	if err := enqueue(ctx, tx, prefix+"-low", low, high, msgID, event, now); err != nil {
		return err
	}
	return enqueue(ctx, tx, prefix+"-high", high, low, msgID, event, now)
}

// StartDelivery retries committed hints. Duplicate deliveries use the same ID.
func (s *Server) StartDelivery(ctx context.Context) {
	go s.deliverGroupLoop(ctx)
	go s.scanStreams(ctx)
	go s.publishBotEvents(ctx)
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
	var pending []model.Outbox
	limit := uint32(32)
	now := time.Now().UnixMilli()
	if err := s.db.Select(ctx, &pending, db.Query{
		Where: []db.Where{rangeWhere("due_at_ms", db.LessOrEqual, now)},
		Order: []db.Order{{Column: "due_at_ms"}}, Limit: &limit,
	}); err != nil {
		slog.WarnContext(ctx, "read message outbox", "error", err)
		return
	}
	for _, hint := range pending {
		if ctx.Err() != nil {
			return
		}
		attempt, cancel := context.WithTimeout(ctx, 5*time.Second)
		err := s.deliver(attempt, hint)
		cancel()
		if err != nil {
			slog.WarnContext(ctx, "publish message hint", "event_id", hint.Id, "error", err)
			_, err = s.db.Update(ctx, &hint, db.Set{"due_at_ms": time.Now().Add(5 * time.Second).UnixMilli()}, eq("id", hint.Id))
		} else {
			_, err = s.db.Delete(ctx, &hint, eq("id", hint.Id))
		}
		if err != nil {
			slog.WarnContext(ctx, "update message outbox", "event_id", hint.Id, "error", err)
		}
	}
}

func (s *Server) deliver(ctx context.Context, hint model.Outbox) error {
	if hint.EventType == "message.peer_read" {
		share, err := s.receiptsAllowed(ctx, hint.UserId, hint.PeerId)
		if err != nil || !share {
			return err
		}
	}
	notice := &pb.NotificationHint{PeerId: hint.PeerId, MsgId: hint.MsgId}
	if hint.EventType == blockWritten {
		notice.BlockId = proto.Int64(hint.BlockId)
	}
	payload, err := proto.Marshal(notice)
	if err != nil {
		return err
	}
	notification := &mqttpb.Notification{EventId: hint.Id, EventType: hint.EventType, SchemaVersion: 1, Payload: payload}
	return s.publishHint(ctx, hint.UserId, notification)
}

func (s *Server) publishHint(ctx context.Context, userID int64, notification *mqttpb.Notification) error {
	// Storage keys are colon-delimited. MQTT event identifiers allow only name characters.
	if notification.EventType == blockWritten {
		notification.EventId = strings.ReplaceAll(notification.EventId, ":", "-")
	}
	after := ""
	for {
		page, err := s.mqtt.ListDevices(ctx, &mqttpb.ListDevicesRequest{UserId: userID, AfterDeviceId: after, Limit: 100})
		if err != nil {
			return err
		}
		var devices []string
		for _, device := range page.Devices {
			if device.Online {
				devices = append(devices, device.DeviceId)
			}
		}
		if len(devices) != 0 {
			active, err := s.users.ListActiveSessionDevices(ctx, &userpb.ActiveSessionDevicesRequest{DeviceIds: devices})
			if err != nil {
				return err
			}
			devices = active.DeviceIds
		}
		if len(devices) != 0 {
			result, err := s.mqtt.Publish(ctx, &mqttpb.PublishRequest{UserId: userID, DeviceIds: devices, Notification: notification})
			if err != nil {
				return err
			}
			for _, target := range result.Results {
				switch target.Status.GetCode() {
				case mqttpb.ErrorCode_MQTT_SUCCESS, mqttpb.ErrorCode_MQTT_OFFLINE,
					mqttpb.ErrorCode_MQTT_DEVICE_INACTIVE, mqttpb.ErrorCode_MQTT_NOT_FOUND:
					// The offline device can discover the change through sync.
				default:
					return fmt.Errorf("MQTT device publish: %s", target.Status.GetCode())
				}
			}
		}
		after = page.GetNextAfterDeviceId()
		if after == "" {
			return nil
		}
	}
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
