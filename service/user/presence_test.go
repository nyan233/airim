package user

import (
	"errors"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

func TestPresenceProgress(t *testing.T) {
	last := &model.PresenceCursor{ShardSeq: 5, EventId: "evt-5"}
	for _, tc := range []struct {
		id            string
		seq           int64
		advance, fail bool
	}{
		{"evt-4", 4, false, false},
		{"evt-5", 5, false, false},
		{"collision", 5, false, true},
		{"evt-6", 6, true, false},
		{"gap", 7, false, true},
	} {
		got, err := advancePresence(last, &mqttpb.DevicePresenceEvent{EventId: tc.id, ShardSeq: tc.seq})
		if got != tc.advance || (err != nil) != tc.fail {
			t.Errorf("%s: advance=%v, err=%v", tc.id, got, err)
		}
	}
}

func TestRouteTakeoverAndReplay(t *testing.T) {
	a := &model.DeviceRoute{Online: true, NodeId: "A", ConnectionId: "1", PresenceVersion: 1}
	b := &model.DeviceRoute{Online: true, NodeId: "B", ConnectionId: "2", PresenceVersion: 2}
	late := &model.DeviceRoute{NodeId: "A", ConnectionId: "1", PresenceVersion: 3}
	offline := &model.DeviceRoute{NodeId: "B", ConnectionId: "2", PresenceVersion: 3}
	if !replacesRoute(a, b) || replacesRoute(b, a) || replacesRoute(b, late) {
		t.Fatal("A must not reclaim or clear B's route")
	}
	if !replacesRoute(b, offline) || replacesRoute(offline, b) {
		t.Fatal("replayed online event resurrected a closed connection")
	}
}

func TestPresenceInternalOnly(t *testing.T) {
	s := new(Server)
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "gateway"})
	_, err := s.HandleDevicePresence(ctx, &mqpb.DeliveryRequest{})
	var remote *rpc.RemoteError
	if !errors.As(err, &remote) || remote.Source != "user" || remote.Code != int32(pb.ErrorCode_USER_FORBIDDEN) {
		t.Fatal(err)
	}
	_, err = s.ListDeviceRoutes(ctx, &pb.DeviceRoutesRequest{UserId: 1})
	if !errors.As(err, &remote) || remote.Source != "user" || remote.Code != int32(pb.ErrorCode_USER_FORBIDDEN) {
		t.Fatal(err)
	}
}
