package main

import (
	"bytes"
	"strings"
	"testing"

	"github.com/DrmagicE/gmqtt/pkg/packets"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestBatchPublishOnlyTouchesLocalConnections(t *testing.T) {
	s := newServer(nil, "a") // No database or Valkey client, even for missing connections.
	s.ready.Store(true)
	a, b, missing := "d_"+strings.Repeat("1", 32), "d_"+strings.Repeat("2", 32), "d_"+strings.Repeat("3", 32)
	wireA, wireB := &testWire{}, &testWire{}
	add := func(id string, user int64, wire *testWire) {
		s.active[id] = &wsConn{wire: wire, deviceSession: deviceSession{deviceID: id, userID: user, connectionID: "now", version: packets.Version311, topic: id + "/events", subscribed: true}}
	}
	add(a, 10, wireA)
	add(b, 20, wireB)
	item := func(user int64, id, event string) *pb.PublishRequest {
		return &pb.PublishRequest{UserId: user, Notification: &pb.Notification{EventId: event, EventType: "message.new", SchemaVersion: 1}, Targets: []*pb.PublishTarget{{DeviceId: id, ConnectionId: "now"}}}
	}
	first := item(10, a, "first")
	first.Targets = append(first.Targets, &pb.PublishTarget{DeviceId: missing, ConnectionId: "gone"})
	stale := item(20, b, "stale")
	stale.Targets[0].ConnectionId = "old"
	req := &pb.BatchPublishRequest{NodeId: "a", Items: []*pb.PublishRequest{first, item(20, b, "second"), stale, item(20, a, "wrong-user")}}
	r, err := s.BatchPublish(t.Context(), req)
	if err != nil || r.RPCError() != nil || len(r.Items) != 4 {
		t.Fatalf("publish: %v %v", r, err)
	}
	if r.Items[0].Results[0].Status.Code != 0 || r.Items[1].Results[0].Status.Code != 0 ||
		r.Items[0].Results[1].Status.Code != int32(pb.ErrorCode_MQTT_VERSION_CONFLICT) ||
		r.Items[2].Results[0].Status.Code != int32(pb.ErrorCode_MQTT_VERSION_CONFLICT) ||
		r.Items[3].Results[0].Status.Code != int32(pb.ErrorCode_MQTT_FORBIDDEN) {
		t.Fatal(r)
	}
	req.NodeId = "b"
	if wrong, _ := s.BatchPublish(t.Context(), req); wrong.Status.Code != int32(pb.ErrorCode_MQTT_VERSION_CONFLICT) {
		t.Fatal(wrong)
	}
	for wire, want := range map[*testWire]string{wireA: "first", wireB: "second"} {
		if len(wire.sent) != 1 {
			t.Fatalf("%s got %d packets", want, len(wire.sent))
		}
		reader := packets.NewReader(bytes.NewReader(wire.sent[0]))
		reader.SetVersion(packets.Version311)
		p, err := reader.ReadPacket()
		if err != nil {
			t.Fatal(err)
		}
		var n pb.Notification
		if err := proto.Unmarshal(p.(*packets.Publish).Payload, &n); err != nil || n.EventId != want {
			t.Fatalf("got %s, want %s, error %v", n.EventId, want, err)
		}
	}
}

func TestDeviceFilterBeforePaging(t *testing.T) {
	all := []*pb.Device{{DeviceId: "a"}, {DeviceId: "b", Online: true}, {DeviceId: "c", Online: true}}
	for _, test := range []struct {
		filter      *bool
		first, next string
	}{
		{nil, "a", "a"}, {proto.Bool(true), "b", "b"}, {proto.Bool(false), "a", ""},
	} {
		rows := filterOnline(append([]*pb.Device(nil), all...), test.filter)
		p := devicePage(rows, 1)
		if len(p.Devices) != 1 || p.Devices[0].DeviceId != test.first || p.NextAfterDeviceId != test.next {
			t.Fatal(p)
		}
	}
}
