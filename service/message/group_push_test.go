package message

import (
	"errors"
	"testing"

	mp "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	"github.com/spaolacci/murmur3"
	"google.golang.org/protobuf/proto"
)

func TestGroupBroadcastMergesByGroupAndKeepsOtherSender(t *testing.T) {
	var hints directHints
	for _, h := range []struct {
		id     int64
		device string
	}{{4, "a"}, {2, "b"}, {6, "c"}, {3, "b"}, {7, "c"}} {
		conversationTarget{group: "room", device: h.device}.notifyMessage(&hints, nil, h.id, "message.new").entry = testPushEntry(7, h.id)
	}
	conversationTarget{group: "room"}.notifyMessage(&hints, nil, 1, "message.revoked")
	hints = append(hints, directHint{groupID: "room", kind: blockWritten, eventID: "block:0", msgID: 2, blockID: 0})
	conversationTarget{group: "other", device: "x"}.notifyMessage(&hints, nil, 1, "message.new").entry = testPushEntry(7, 1)
	req := testPushBatch(t, hints...)
	if m := req.Items[0].Message; m.Hash != murmur3.Sum64([]byte("room")) || m.PartitionKey != "room" {
		t.Fatal(m)
	}
	groups, err := broadcasts(req)
	if err != nil || len(groups) != 4 {
		t.Fatal(groups, err)
	}
	p, err := groups[0].request()
	if err != nil || p.OverrideDeviceId != "c" {
		t.Fatal(p, err)
	}
	check := func(n *mp.Notification, id int64) {
		h := new(pb.NotificationHint)
		if err := proto.Unmarshal(n.Payload, h); err != nil || h.MsgId != id || h.ExcludeDeviceId != "" || h.GroupId != "room" ||
			len(h.Entries) != 1 || h.Entries[0].MsgId != id || h.Entries[0].ClientMsgId != "" || h.Entries[0].Content.GetText().GetText() != "hello" {
			t.Fatal(h, err)
		}
	}
	check(p.Notification, 7)
	check(p.OverrideNotification, 4)
	single, _ := groups[3].request()
	if single.OverrideNotification != nil || single.OverrideDeviceId != "x" {
		t.Fatal(single)
	}
	s := new(Server)
	res := s.deliverBroadcasts(req, groups, func(g *broadcast) error {
		if g == groups[0] {
			return errors.New("offline")
		}
		return nil
	})
	for i, r := range res.Results {
		if r.Retryable != (i < 5) {
			t.Fatal(i, r)
		}
	}
}

func TestGroupEventVersionAndRevokeOrdering(t *testing.T) {
	var hints directHints
	room := conversationTarget{owner: 7, group: "room", device: "phone"}
	room.notifyMessage(&hints, nil, 4, "message.new").entry = testPushEntry(7, 4)
	room.notifyMessage(&hints, nil, 4, "message.revoked")
	req := testPushBatch(t, hints...)
	m, revoke := req.Items[0].Message, req.Items[1].Message
	if m.Hash != revoke.Hash || m.Topic != revoke.Topic || m.EventId == revoke.EventId {
		t.Fatal("group send and revoke must share an ordered stream")
	}
	m.Topic, m.SchemaVersion = legacyGroupPushTopic, 1
	if _, err := broadcasts(req); err == nil {
		t.Fatal("old topics cannot supply content")
	}
	m.Payload, _ = proto.Marshal(&pb.NotificationHint{GroupId: "room", MsgId: 4})
	req.Items = req.Items[:1]
	groups, err := broadcasts(req)
	if err != nil || len(groups) != 1 {
		t.Fatal("rejected legacy group event", err)
	}
	r, err := groups[0].request()
	var got pb.NotificationHint
	if err != nil || proto.Unmarshal(r.Notification.Payload, &got) != nil || got.MsgId != 4 || len(got.Entries) != 0 {
		t.Fatal("legacy group events must still wake sync")
	}
}

func TestSmallGroupPreservesOriginOverride(t *testing.T) {
	n := &mp.Notification{EventId: "latest"}
	req := &mp.PublishSubscriptionRequest{Notification: n, OverrideDeviceId: "self"}
	for _, override := range []*mp.Notification{nil, {EventId: "previous"}} {
		req.OverrideNotification = override
		jobs := memberHints(req, []int64{1, 2})
		if len(jobs) != 2 || jobs[1].UserID != 2 {
			t.Fatal(jobs)
		}
		for _, job := range jobs {
			if v, ok := job.ByDevice["self"]; !ok || v != override || job.Notification != n {
				t.Fatal(job)
			}
		}
	}
}
