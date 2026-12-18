package client

import (
	"context"
	"errors"
	"slices"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	mp "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

type deliveryFixture struct {
	t                       *testing.T
	reads, filters, repairs int
}

func (f *deliveryFixture) BatchListDevices(_ context.Context, req *mp.BatchListDevicesRequest) (*mp.BatchListDevicesResponse, error) {
	f.reads++
	if !req.GetOnline() || req.Refresh != (f.reads == 2) {
		f.t.Fatalf("unexpected lookup: %v", req)
	}
	route := func(user int64, id string) *mp.Device {
		return &mp.Device{UserId: user, DeviceId: id, Status: mp.DeviceStatus_DEVICE_ACTIVE, Online: true, NodeId: "a", ConnectionId: "old"}
	}
	moved := route(1, "mobile")
	pages := map[int64]*mp.DevicePage{1: {Devices: []*mp.Device{route(1, "desktop"), moved, route(1, "logged-out")}}}
	if req.Refresh {
		if !slices.Equal(req.UserIds, []int64{1}) {
			f.t.Fatal("successful user retried")
		}
		moved.NodeId, moved.ConnectionId = "b", "new"
	} else {
		if len(req.UserIds) != 2 {
			f.t.Fatal("expected both users in one request")
		}
		pages[2] = &mp.DevicePage{Devices: []*mp.Device{route(2, "tablet")}}
	}
	return &mp.BatchListDevicesResponse{Users: pages}, nil
}
func (f *deliveryFixture) DisconnectDevice(_ context.Context, r *mp.DeviceRequest) (*mp.DeviceResponse, error) {
	f.repairs++
	if r.UserId != 1 || r.DeviceId != "mobile" || r.ConnectionId != "old" {
		f.t.Fatalf("wrong repair %v", r)
	}
	return nil, &rpc.RemoteError{Source: "mqtt", Code: int32(mp.ErrorCode_MQTT_VERSION_CONFLICT)}
}
func (f *deliveryFixture) ListActiveSessionDevices(_ context.Context, r *userpb.ActiveSessionDevicesRequest) (*userpb.ActiveSessionDevicesResponse, error) {
	f.filters++
	if f.filters == 1 && len(r.DeviceIds) != 4 || f.filters == 2 && !slices.Equal(r.DeviceIds, []string{"mobile"}) {
		f.t.Fatal(r)
	}
	var out userpb.ActiveSessionDevicesResponse
	for _, id := range r.DeviceIds {
		if id != "logged-out" {
			out.DeviceIds = append(out.DeviceIds, id)
		}
	}
	return &out, nil
}

func TestDispatchOnlyRetriesMovedDevice(t *testing.T) {
	f := &deliveryFixture{t: t}
	calls := 0
	d := dispatcher{routes: f, sessions: f, discover: func(context.Context, string) ([]rpc.Node, error) {
		return []rpc.Node{{ID: "a", Address: "A"}, {ID: "b", Address: "B"}}, nil
	}, publish: func(_ context.Context, addr string, req *mp.BatchPublishRequest) (*mp.BatchPublishResponse, error) {
		calls++
		if calls == 1 && (req.NodeId != "a" || addr != "A" || len(req.Items) != 2) {
			t.Fatalf("not batched: %v", req)
		}
		if calls == 2 && (req.NodeId != "b" || addr != "B" || len(req.Items) != 1) {
			t.Fatalf("bad retry: %v", req)
		}
		resp := &mp.BatchPublishResponse{}
		for _, item := range req.Items {
			if item.Notification.EventId != map[int64]string{1: "one", 2: "two"}[item.UserId] {
				t.Fatal("notification mismatch")
			}
			if calls == 1 && len(item.Targets) != map[int64]int{1: 2, 2: 1}[item.UserId] {
				t.Fatal(item)
			}
			if calls == 2 && (len(item.Targets) != 1 || item.Targets[0].DeviceId != "mobile" || item.Targets[0].ConnectionId != "new") {
				t.Fatal("retried successful target")
			}
			r := &mp.PublishResponse{Status: &mp.Status{Source: "mqtt"}}
			for _, target := range item.Targets {
				st := &mp.Status{Source: "mqtt"}
				if target.DeviceId == "logged-out" {
					t.Fatal("logged-out device")
				}
				if target.DeviceId == "mobile" && calls == 1 {
					st.Code = int32(mp.ErrorCode_MQTT_VERSION_CONFLICT)
				}
				r.Results = append(r.Results, &mp.PublishResult{DeviceId: target.DeviceId, Status: st})
			}
			resp.Items = append(resp.Items, r)
		}
		return resp, nil
	}}
	errs := d.dispatch(t.Context(), []Hint{{UserID: 1, Notification: &mp.Notification{EventId: "one"}}, {UserID: 2, Notification: &mp.Notification{EventId: "two"}}})
	if errs[0] != nil || errs[1] != nil || calls != 2 || f.reads != 2 || f.filters != 2 || f.repairs != 1 {
		t.Fatalf("errors=%v calls=%d fixture=%+v", errs, calls, f)
	}
}

func TestDispatchSkipsSelfBeforeSessionLookup(t *testing.T) {
	f := &deliveryFixture{t: t}
	d := dispatcher{routes: f, sessions: f}
	// No call to User or MQTT Publish is needed if every device is excluded.
	results := d.dispatch(t.Context(), []Hint{
		{UserID: 1, Notification: &mp.Notification{EventId: "own"}, ByDevice: map[string]*mp.Notification{"desktop": nil, "mobile": nil, "logged-out": nil}},
		{UserID: 2, Notification: &mp.Notification{EventId: "own2"}, ByDevice: map[string]*mp.Notification{"tablet": nil}},
	})
	if results[0] != nil || results[1] != nil || f.reads != 1 || f.filters != 0 {
		t.Fatal(results, f)
	}
}

func TestDispatchDeviceOverridesSurviveMove(t *testing.T) {
	f := &deliveryFixture{t: t}
	var deliveries []string
	d := dispatcher{routes: f, sessions: f, discover: func(context.Context, string) ([]rpc.Node, error) {
		return []rpc.Node{{ID: "a", Address: "A"}, {ID: "b", Address: "B"}}, nil
	}, publish: func(_ context.Context, addr string, req *mp.BatchPublishRequest) (*mp.BatchPublishResponse, error) {
		resp := new(mp.BatchPublishResponse)
		for _, item := range req.Items {
			r := &mp.PublishResponse{Status: &mp.Status{Source: "mqtt"}}
			for _, target := range item.Targets {
				deliveries = append(deliveries, addr+"/"+target.DeviceId+"/"+item.Notification.EventId)
				st := &mp.Status{Source: "mqtt"}
				if addr == "A" && target.DeviceId == "mobile" {
					st.Code = int32(mp.ErrorCode_MQTT_VERSION_CONFLICT)
				}
				r.Results = append(r.Results, &mp.PublishResult{DeviceId: target.DeviceId, Status: st})
			}
			resp.Items = append(resp.Items, r)
		}
		return resp, nil
	}}
	results := d.dispatch(t.Context(), []Hint{
		{UserID: 1, Notification: &mp.Notification{EventId: "all"}, ByDevice: map[string]*mp.Notification{"mobile": {EventId: "filtered"}}},
		{UserID: 2, Notification: &mp.Notification{EventId: "peer"}},
	})
	slices.Sort(deliveries)
	want := []string{"A/desktop/all", "A/mobile/filtered", "A/tablet/peer", "B/mobile/filtered"}
	if results[0] != nil || results[1] != nil || !slices.Equal(deliveries, want) {
		t.Fatal(results, deliveries)
	}
}

func TestAmbiguousPublishNeverRetiresAConnection(t *testing.T) {
	call := nodeCall{request: &mp.BatchPublishRequest{Items: []*mp.PublishRequest{{Targets: []*mp.PublishTarget{{DeviceId: "device", ConnectionId: "id"}}}}}, indices: []int{0}, err: errors.New("connection reset")}
	results := make([]error, 1)
	retry := make(retrySet)
	call.collect(results, retry, true)
	if cid, ok := retry[destination{0, "device"}]; !ok || cid != "" || results[0] != nil {
		t.Fatal("transport failure caused route cleanup")
	}
	call.collect(results, retry, false)
	if !errors.Is(results[0], call.err) {
		t.Fatal("second failure not reported")
	}
}
