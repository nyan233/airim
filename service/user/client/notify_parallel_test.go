package client

import (
	"context"
	"errors"
	"fmt"
	"github.com/nyan233/airim/infra/rpc"
	mp "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	up "github.com/nyan233/airim/service/user/client/pb"
	"testing"
	"time"
)

type eightBrokers struct{ routeStore }

func (eightBrokers) BatchListDevices(_ context.Context, req *mp.BatchListDevicesRequest) (*mp.BatchListDevicesResponse, error) {
	if len(req.UserIds) != 100 || !req.GetOnline() {
		return nil, errors.New("expected one online route lookup for 100 members")
	}
	pages := map[int64]*mp.DevicePage{}
	for _, id := range req.UserIds {
		pages[id] = &mp.DevicePage{Devices: []*mp.Device{{DeviceId: fmt.Sprint(id), UserId: id, NodeId: fmt.Sprint(id % 8), Online: true, Status: mp.DeviceStatus_DEVICE_ACTIVE, ConnectionId: "live"}}}
	}
	return &mp.BatchListDevicesResponse{Users: pages}, nil
}

func (eightBrokers) ListActiveSessionDevices(_ context.Context, r *up.ActiveSessionDevicesRequest) (*up.ActiveSessionDevicesResponse, error) {
	return &up.ActiveSessionDevicesResponse{DeviceIds: r.DeviceIds}, nil
}

func TestHundredMembersPublishToEightBrokersConcurrently(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 3*time.Second)
	defer cancel()
	arrived := make(chan string, 8)
	release := make(chan struct{})
	d := dispatcher{routes: eightBrokers{}, sessions: eightBrokers{}, discover: func(context.Context, string) ([]rpc.Node, error) {
		var nodes []rpc.Node
		for i := range 8 {
			nodes = append(nodes, rpc.Node{ID: fmt.Sprint(i), Address: fmt.Sprint(i)})
		}
		return nodes, nil
	}, publish: func(ctx context.Context, addr string, r *mp.BatchPublishRequest) (*mp.BatchPublishResponse, error) {
		select {
		case arrived <- addr:
		case <-ctx.Done():
			return nil, ctx.Err()
		}
		select {
		case <-release:
		case <-ctx.Done():
			return nil, ctx.Err()
		}
		resp := &mp.BatchPublishResponse{}
		for _, item := range r.Items {
			if item.UserId == 1 || len(item.Targets) != 1 || addr != fmt.Sprint(item.UserId%8) {
				return nil, errors.New("incorrect recipient or broker")
			}
			resp.Items = append(resp.Items, &mp.PublishResponse{Status: &mp.Status{Source: "mqtt"}, Results: []*mp.PublishResult{{DeviceId: item.Targets[0].DeviceId, Status: &mp.Status{Source: "mqtt"}}}})
		}
		return resp, nil
	}}
	hints := make([]Hint, 100)
	for i := range hints {
		hints[i] = Hint{UserID: int64(i + 1), Notification: &mp.Notification{EventId: "update"}, ByDevice: map[string]*mp.Notification{"1": nil}}
	}
	done := make(chan []error, 1)
	go func() { done <- d.dispatch(ctx, hints) }()
	seen := map[string]bool{}
	for range 8 {
		select {
		case addr := <-arrived:
			seen[addr] = true
		case <-ctx.Done():
			t.Fatalf("only %d of 8 brokers called before the first returned", len(seen))
		}
	}
	close(release)
	if err := errors.Join((<-done)...); err != nil || len(seen) != 8 {
		t.Fatal(err, seen)
	}
}
