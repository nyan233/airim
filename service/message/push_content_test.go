package message

import (
	"context"
	"errors"
	"strings"
	"testing"

	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"google.golang.org/protobuf/proto"
)

func TestPrivatePushVisibleEntries(t *testing.T) {
	h := newTestHint(7, 3, 13, 1)
	h.excludeDeviceID = "phone"
	h.entry.Kind = pb.Kind_KIND_ENCRYPTED
	h.entry.Content = &pb.MessageContent{Body: &pb.MessageContent_Encrypted{
		Encrypted: &pb.EncryptedContent{Protocol: "test", Envelopes: []*pb.DeviceEnvelope{
			{DeviceId: "other"}, {DeviceId: "laptop"}, {DeviceId: "sender"},
		}},
	}}
	req := testPushBatch(t, h)
	// A fresh consumer has no cache or message database. Both projections
	// and a retry must be reconstructible from the same durable event.
	for _, failed := range []int{0, 1, -1} {
		reply, err := new(Server).handlePrivatePush(t.Context(), req, func(_ context.Context, jobs []user.Hint) []error {
			if len(jobs) != 2 {
				t.Fatalf("expected both private audiences, got %d", len(jobs))
			}
			for _, job := range jobs {
				sender := job.UserID == 7
				if !sender && job.UserID != 3 {
					t.Fatal("unexpected recipient")
				}
				if override, ok := job.ByDevice["phone"]; sender != ok || override != nil {
					t.Fatal("wrong originating device exclusion")
				}
				var base pb.NotificationHint
				if proto.Unmarshal(job.Notification.Payload, &base) != nil || len(base.Updates[0].Entries) != 0 {
					t.Fatal("unfiltered entry in shared notification")
				}
				for _, device := range []string{"other", "laptop", "unselected"} {
					var hint pb.NotificationHint
					if err := proto.Unmarshal(job.Prepare(device, job.Notification).Payload, &hint); err != nil {
						t.Fatal(err)
					}
					got := hint.Updates[0].Entries
					if len(got) != 1 || got[0].MsgId != 1 || (got[0].ClientMsgId == "client") != sender ||
						hint.PeerId != 10-job.UserID || hint.ExcludeDeviceId != "" {
						t.Fatal("wrong device projection")
					}
					if device == "unselected" {
						if got[0].Content != nil {
							t.Fatal("leaked ciphertext")
						}
					} else if env := got[0].Content.GetEncrypted().GetEnvelopes(); len(env) != 1 || env[0].DeviceId != device {
						t.Fatal("wrong envelope")
					}
				}
			}
			result := make([]error, len(jobs))
			if failed >= 0 {
				result[failed] = errors.New("offline broker")
			}
			return result
		})
		if err != nil || len(reply.Results) != 1 || reply.Results[0].Retryable != (failed >= 0) {
			t.Fatal("failure from either side must retry the conversation event", err, reply)
		}
	}
}

func TestQueueValidatesContent(t *testing.T) {
	for _, edit := range []func(*pb.ConversationUpdate){
		func(u *pb.ConversationUpdate) { u.Entries = nil },
		func(u *pb.ConversationUpdate) { u.Entries[0].SenderId = 88 },
		func(u *pb.ConversationUpdate) { u.Entries[0].MsgId++ },
		func(u *pb.ConversationUpdate) { u.Entries[0].Content = nil },
		func(u *pb.ConversationUpdate) { u.Entries[0].RevokedAtMs = 42 },
	} {
		req := testPushBatch(t, newTestHint(7, 3, 13, 2))
		m := req.Items[0].Message
		var h pb.NotificationHint
		if err := proto.Unmarshal(m.Payload, &h); err != nil {
			t.Fatal(err)
		}
		edit(h.Updates[0])
		m.Payload, _ = proto.Marshal(&h)
		if _, err := groupPush(req); err == nil {
			t.Fatal("invalid entry accepted")
		}
	}
}

func TestPushPacketBudget(t *testing.T) {
	base := &mqtt.Notification{EventId: "e", Payload: []byte("original")}
	large := &pb.Entry{Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: strings.Repeat("x", 8192)}}}}
	h := &pb.NotificationHint{GroupId: "room", MsgId: 8}
	for range 8 {
		h.Entries = append(h.Entries, large)
	}
	if withContent(base, h) != base {
		t.Fatal("oversized push must retain legacy hint")
	}
}
