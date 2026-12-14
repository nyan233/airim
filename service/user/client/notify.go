package client

import (
	"context"
	"fmt"

	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

type ActiveSessions interface {
	ListActiveSessionDevices(context.Context, *userpb.ActiveSessionDevicesRequest) (*userpb.ActiveSessionDevicesResponse, error)
}

// PublishHint delivers an outbox hint only to online devices with a live session.
func PublishHint(ctx context.Context, broker *mqtt.Client, sessions ActiveSessions, userID int64, notification *mqttpb.Notification) error {
	after := ""
	for {
		page, err := broker.ListDevices(ctx, &mqttpb.ListDevicesRequest{UserId: userID, AfterDeviceId: after, Limit: 100})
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
			active, err := sessions.ListActiveSessionDevices(ctx, &userpb.ActiveSessionDevicesRequest{DeviceIds: devices})
			if err != nil {
				return err
			}
			devices = active.DeviceIds
		}
		if len(devices) != 0 {
			result, err := broker.Publish(ctx, &mqttpb.PublishRequest{UserId: userID, DeviceIds: devices, Notification: notification})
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
