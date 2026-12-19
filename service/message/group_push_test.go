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
		conversationTarget{group: "room", device: h.device}.notifyMessage(&hints, nil, h.id, "message.new")
	}
	conversationTarget{group: "room"}.notifyMessage(&hints, nil, 1, "message.revoked")
	hints = append(hints, directHint{groupID: "room", kind: blockWritten, eventID: "block:0", msgID: 2, blockID: 0})
	conversationTarget{group: "other", device: "x"}.notifyMessage(&hints, nil, 1, "message.new")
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
		if err := proto.Unmarshal(n.Payload, h); err != nil || h.MsgId != id || h.ExcludeDeviceId != "" || h.GroupId != "room" {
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
