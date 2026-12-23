package user

import (
	"context"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

type policyBus struct {
	mq.NotificationBus
	events  []*mqpb.Message
	partial bool
}

func (b *policyBus) PublishBatch(_ context.Context, r *mqpb.PublishBatchRequest) (*mqpb.PublishBatchResponse, error) {
	b.events = append(b.events, r.Messages...)
	out := new(mqpb.PublishBatchResponse)
	for i, m := range r.Messages {
		ack := &mqpb.PublishResponse{Location: &mqpb.Location{Topic: m.Topic}}
		if b.partial && i == 1 {
			ack.Status = &mqpb.Status{Code: int32(mqpb.ErrorCode_MQ_BUSY)}
		}
		out.Results = append(out.Results, ack)
	}
	return out, nil
}

func TestPolicyHintsOnlyOnBlockTransition(t *testing.T) {
	dbtest.Isolate(t)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1"})
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	if err = migrate(ctx, orm); err != nil {
		t.Fatal(err)
	}
	for i, account := range []string{"alice", "bob"} {
		if _, err = orm.Insert(ctx, &model.User{Id: int64(i + 1), Account: account}); err != nil {
			t.Fatal(err)
		}
	}
	bus := new(policyBus)
	s := &Server{orm: orm, store: &databaseStore{orm: orm}, now: time.Now, notifications: mq.NewNotifications(bus, ServiceName, policyEvent)}
	set := func(blocked, muted bool) {
		t.Helper()
		if _, err := s.SetConversationPreferences(ctx, &pb.SetConversationPreferencesRequest{PeerId: 2, Blocked: &blocked, Muted: &muted}); err != nil {
			t.Fatal(err)
		}
	}
	set(false, true)
	set(true, true)
	set(true, false)
	if len(bus.events) != 2 || bus.events[0].EventId == bus.events[1].EventId {
		t.Fatal(bus.events)
	}
	for i, m := range bus.events {
		if m.Topic != "user.notifications.v1" || m.EventType != "timeline.invalidated" || len(m.Payload) != 0 || m.PartitionKey != []string{"1", "2"}[i] {
			t.Fatal(m)
		}
	}
	bus.partial = true
	set(false, false)
	var rows []model.PolicyOutbox
	if err = orm.Select(ctx, &rows, db.Query{}); err != nil || len(rows) != 1 || rows[0].UserId != 2 || len(bus.events) != 4 || rows[0].EventId != bus.events[3].EventId {
		t.Fatal("only the missing receipt should be persisted", rows, err)
	}
	req := &mqpb.DeliveryRequest{SubscriptionId: "user-notifications-v1", Message: bus.events[0]}
	if _, err = s.HandleNotification(ctx, req); err == nil {
		t.Fatal("external delivery accepted")
	}
	req.Message.Payload = []byte("unexpected")
	if _, err = s.HandleNotification(rpc.WithHeaders(ctx, rpc.Headers{FromService: "mq"}), req); err == nil {
		t.Fatal("unexpected payload accepted")
	}
}
