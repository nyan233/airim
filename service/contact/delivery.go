package contact

import (
	"context"
	"fmt"
	"log/slog"
	"time"

	db "github.com/nyan233/airim/infra/service/database/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/contact/client/model"
	"github.com/nyan233/airim/service/contact/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

// StartDelivery retries committed hints. Duplicate deliveries use the same ID.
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
	var pending []model.Outbox
	limit := uint32(32)
	now := time.Now().UnixMilli()
	if err := s.db.Select(ctx, &pending, db.Query{
		Where: []db.Where{{Column: "due_at_ms", Comparison: db.LessOrEqual, Value: now}},
		Order: []db.Order{{Column: "due_at_ms"}}, Limit: &limit,
	}); err != nil {
		slog.WarnContext(ctx, "read contact outbox", "error", err)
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
			slog.WarnContext(ctx, "publish contact hint", "event_id", hint.Id, "error", err)
			_, err = s.db.Update(ctx, &hint, db.Set{"due_at_ms": time.Now().Add(5 * time.Second).UnixMilli()}, eq("id", hint.Id))
		} else {
			_, err = s.db.Delete(ctx, &hint, eq("id", hint.Id))
		}
		if err != nil {
			slog.WarnContext(ctx, "update contact outbox", "event_id", hint.Id, "error", err)
		}
	}
}

func (s *Server) deliver(ctx context.Context, hint model.Outbox) error {
	notification, err := contactNotification(hint)
	if err != nil {
		return err
	}
	return s.publishHint(ctx, hint.UserId, notification)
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

func (s *Server) publishHint(ctx context.Context, userID int64, notification *mqttpb.Notification) error {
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
