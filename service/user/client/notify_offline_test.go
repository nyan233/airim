package client

import (
	"context"
	"errors"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	mp "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

type testRoutes struct {
	*testing.T
	firstOnline bool
	pages       int
	incomplete  bool
}

func (f *testRoutes) BatchListDevices(_ context.Context, r *mp.BatchListDevicesRequest) (*mp.BatchListDevicesResponse, error) {
	f.pages++
	if r.Online != nil || !r.Refresh {
		f.Fatal("expected authoritative all-device query")
	}
	if f.pages > 1 && f.incomplete {
		return &mp.BatchListDevicesResponse{}, nil
	}
	device := &mp.Device{UserId: 2, DeviceId: "phone", Status: mp.DeviceStatus_DEVICE_ACTIVE, Online: f.firstOnline && f.pages == 1, NodeId: "n", ConnectionId: "original"}
	page := &mp.DevicePage{Devices: []*mp.Device{device, {UserId: 2, DeviceId: "expired", Status: mp.DeviceStatus_DEVICE_ACTIVE}}}
	if f.incomplete {
		page.NextAfterDeviceId = "phone"
	}
	return &mp.BatchListDevicesResponse{Users: map[int64]*mp.DevicePage{2: page}}, nil
}
func (f *testRoutes) DisconnectDevice(context.Context, *mp.DeviceRequest) (*mp.DeviceResponse, error) {
	f.Fatal("cannot disconnect a device on an ambiguous failure or offline response")
	return nil, nil
}
func (f *testRoutes) ListActiveSessionDevices(context.Context, *userpb.ActiveSessionDevicesRequest) (*userpb.ActiveSessionDevicesResponse, error) {
	return &userpb.ActiveSessionDevicesResponse{DeviceIds: []string{"phone"}}, nil
}
func TestFallbackRequiresConfirmedOffline(t *testing.T) {
	for _, test := range []struct {
		name                           string
		connected, timeout, incomplete bool
		code                           mp.ErrorCode
		want                           string
		retry                          bool
	}{
		{"already offline", false, false, false, 0, "offline", false},
		{"scheduled", true, false, false, 0, "online", false},
		{"offline after refresh", true, false, false, mp.ErrorCode_MQTT_OFFLINE, "offline", false},
		{"busy", true, false, false, mp.ErrorCode_MQTT_BUSY, "", true},
		{"lost response even if now offline", true, true, false, 0, "", true},
		{"incomplete pagination", false, false, true, 0, "", true},
	} {
		t.Run(test.name, func(t *testing.T) {
			r := &testRoutes{T: t, firstOnline: test.connected, incomplete: test.incomplete}
			d := dispatcher{routes: r, sessions: r, discover: func(context.Context, string) ([]rpc.Node, error) { return []rpc.Node{{ID: "n", Address: "test"}}, nil },
				publish: func(context.Context, string, *mp.BatchPublishRequest) (*mp.BatchPublishResponse, error) {
					if test.timeout {
						return nil, errors.New("timeout")
					}
					result := &mp.PublishResult{DeviceId: "phone", Status: &mp.Status{Source: "mqtt", Code: int32(test.code)}}
					return &mp.BatchPublishResponse{Items: []*mp.PublishResponse{{Status: &mp.Status{}, Results: []*mp.PublishResult{result}}}}, nil
				}}
			got := ""
			hint := Hint{UserID: 2, Notification: &mp.Notification{EventId: "1"}, Report: func(device string, online bool) {
				if got != "" || device != "phone" {
					t.Fatal("unexpected target", device)
				}
				got = map[bool]string{true: "online", false: "offline"}[online]
			}}
			err := d.dispatch(t.Context(), []Hint{hint})[0]
			if (err != nil) != test.retry || got != test.want {
				t.Fatalf("got %q, %v", got, err)
			}
		})
	}
}
