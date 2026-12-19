package main

import (
	"testing"
	"time"

	"github.com/DrmagicE/gmqtt/pkg/packets"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
)

func TestSubscriptionVersionAndConnectionLifetime(t *testing.T) {
	s := newServer(nil, "n")
	s.ready.Store(true)
	attach := func(id string) *wsConn {
		w := &wsConn{wire: new(testWire), deviceSession: deviceSession{userID: 7, version: packets.Version5, deviceID: id, connectionID: "conn-" + id, topic: id}}
		s.active[id] = w
		s.trackSubscription(w)
		return w
	}
	a, b := attach("phone"), attach("desktop")
	req := &pb.SetSubscriptionsRequest{UserId: 7, Namespace: "group", NodeId: "n", Version: 2, Topics: []string{"new"}}
	bind := func(w *wsConn, v uint64, names ...string) {
		req.Connection = nil
		if w != nil {
			req.Connection = &pb.ConnectionRef{NodeId: "n", DeviceId: w.deviceID, ConnectionId: w.connectionID}
		}
		req.Version = v
		req.Topics = names
		req.AuthExpiresAt = time.Now().Unix() + 120
		if _, err := s.bind(req); err != nil {
			t.Fatal(err)
		}
	}
	publish := func(topic string, want uint32, alt bool) {
		n := &pb.Notification{EventId: "evt", EventType: "message.new", SchemaVersion: 1}
		p := &pb.PublishSubscriptionRequest{Namespace: "group", NodeId: "n", Topic: topic, Notification: n, OverrideDeviceId: "phone"}
		if alt {
			p.OverrideNotification = n
		}
		r := new(pb.PublishSubscriptionResponse)
		if err := s.broadcast(t.Context(), p, r); err != nil || r.Published != want || r.Failed != 0 {
			t.Fatal(topic, r, err)
		}
	}
	bind(nil, 2, "new")
	publish("new", 0, true)
	bind(a, 1, "old")
	bind(b, 2, "new")
	bind(b, 2, "new")
	publish("old", 0, true)
	publish("new", 1, false)
	publish("new", 2, true)
	bind(nil, 3)
	bind(a, 2, "new")
	publish("new", 0, true)
	bind(nil, 4, "room")
	s.subscriptions.topics[topicKey{"group", "room"}][7].bindings[0].expires = 1
	publish("room", 1, true)
	s.releaseSubscriptions(a)
	publish("room", 1, true)
	b.connectionID = "next"
	req.Connection = &pb.ConnectionRef{NodeId: "n", DeviceId: b.deviceID, ConnectionId: "conn-desktop"}
	if _, err := s.bind(req); err == nil {
		t.Fatal("stale connection accepted")
	}
	s.releaseSubscriptions(b)
	if len(s.subscriptions.users) != 0 || len(s.subscriptions.topics) != 0 {
		t.Fatal("subscriptions retained")
	}
}
