//go:build integration

package message

import (
	"crypto/rand"
	"testing"

	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	mq "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestPushContentAfterCommitAndRevoke(t *testing.T) {
	dbtest.Isolate(t)
	t.Setenv("AIRIM_RPC_IDENTITY_KEY", rand.Text()+rand.Text())
	t.Setenv("AIRIM_BOT_EVENTS", "off")
	checks := new(privateChecks)
	checks.serve(t, "contact", "AIRIM_CONTACT_ADDR")
	checks.serve(t, "user", "AIRIM_USER_ADDR")
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1", DeviceID: "phone"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	bus := new(recordingBus)
	s.direct.bus = bus
	for _, body := range []string{"first", "second"} {
		_, err := s.Send(ctx, &pb.SendRequest{
			PeerId: 2, ClientMsgId: body, Kind: pb.Kind_KIND_TEXT,
			Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: body}}},
		})
		if err != nil {
			t.Fatal(err)
		}
	}
	if _, err := s.Revoke(ctx, &pb.MessageRequest{PeerId: 2, MsgId: 1}); err != nil {
		t.Fatal(err)
	}
	if len(bus.messages) != 3 {
		t.Fatalf("got %d events", len(bus.messages))
	}
	for i, m := range bus.messages {
		if m.Hash != privateHash(2, 1) || m.Topic != pushTopic {
			t.Fatal("message and revoke must share an ordered stream")
		}
		req := &mq.DeliveryBatchRequest{Items: []*mq.DeliveryRequest{{Message: m}}}
		groups, err := groupPush(req)
		if err != nil || len(groups) != 2 {
			t.Fatal("missing audience", err)
		}
		for _, g := range groups {
			job, err := g.job()
			if err != nil {
				t.Fatal(err)
			}
			n := job.Notification
			if prepare := g.prepare(); prepare != nil {
				n = prepare("other", n)
			}
			var got pb.NotificationHint
			if err := proto.Unmarshal(n.Payload, &got); err != nil {
				t.Fatal(err)
			}
			if i == 2 {
				if n.EventType != "message.revoked" || got.MsgId != 1 || len(got.Entries)+len(got.Updates) != 0 {
					t.Fatal("revoke must be a separate content-free event")
				}
				continue
			}
			entry := got.Updates[0].Entries[0]
			if entry.Content.GetText().GetText() != []string{"first", "second"}[i] || entry.MsgId != int64(i+1) ||
				(entry.ClientMsgId != "") != (g.user == 1) {
				t.Fatal("committed entry or sender projection missing from MQ")
			}
		}
	}
	// Durable MQ represents the original send. The current sync page must
	// still reflect the later revoke, even with no newer message.
	after := int64(0)
	page, err := s.Sync(ctx, &pb.SyncRequest{PeerId: 2, After: &after})
	if err != nil || len(page.Messages) != 2 || page.Messages[0].RevokedAtMs == 0 || page.Messages[0].Content != nil ||
		page.Messages[1].Content.GetText().GetText() != "second" {
		t.Fatal("sync did not preserve the tombstone", err)
	}
}
