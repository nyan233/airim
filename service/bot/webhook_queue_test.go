package bot

import (
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"sync/atomic"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	"github.com/spaolacci/murmur3"
)

type webhookBus struct {
	topic        *mqpb.Topic
	sub          *mqpb.Subscription
	messages     []*mqpb.Message
	beforeResult func(*mqpb.Message)
	publishErr   error
}

func (b *webhookBus) CreateTopic(_ context.Context, r *mqpb.AdminRequest) (*mqpb.AdminResponse, error) {
	b.topic = r.TopicConfig
	return &mqpb.AdminResponse{}, nil
}
func (b *webhookBus) CreateSubscription(_ context.Context, r *mqpb.AdminRequest) (*mqpb.AdminResponse, error) {
	b.sub = r.SubscriptionConfig
	return &mqpb.AdminResponse{}, nil
}
func (b *webhookBus) PublishBatch(_ context.Context, r *mqpb.PublishBatchRequest) (*mqpb.PublishBatchResponse, error) {
	out := new(mqpb.PublishBatchResponse)
	for _, m := range r.Messages {
		b.messages = append(b.messages, m)
		if b.beforeResult != nil {
			b.beforeResult(m)
		}
		out.Results = append(out.Results, &mqpb.PublishResponse{Location: &mqpb.Location{Topic: m.Topic}})
	}
	return out, b.publishErr
}

func TestWebhookOrderedByMerchantAndBot(t *testing.T) {
	b := new(webhookBus)
	if err := subscribeWebhooks(t.Context(), b); err != nil {
		t.Fatal(err)
	}
	if b.topic.Name != webhookTopic || b.topic.Mode != mqpb.DeliveryMode_ORDERED || b.topic.MaxInflightPerPartition != 1 ||
		b.sub.Topic != b.topic.Name || b.sub.TargetService != "bot" || b.sub.TargetMethod != "HandleWebhook" || b.sub.BatchSize > 1 ||
		time.Duration(b.sub.TimeoutMs)*time.Millisecond <= webhookTimeout+10*time.Second {
		t.Fatalf("bad ordered subscription: %v %v", b.topic, b.sub)
	}
	v := model.Delivery{RecordKey: "ref", BotId: "bot_a", InstallationId: "ins_A", EventId: "evt_a", Payload: []byte("not for MQ")}
	m := webhookMessage(1, &v)
	v.InstallationId = "ins_B"
	v.EventId = "evt_b"
	if m.Hash != murmur3.Sum64([]byte("1/bot_a")) || webhookMessage(1, &v).Hash != m.Hash || webhookMessage(2, &v).Hash == m.Hash || string(m.Payload) != "ref" {
		t.Fatalf("unexpected message %v", m)
	}
	v.BotId = "bot_b"
	if webhookMessage(1, &v).Hash == m.Hash {
		t.Fatal("different bots share a lane")
	}
}

func webhookFixture(t *testing.T, url string) (*Server, destination) {
	t.Helper()
	dbtest.Isolate(t)
	ctx := t.Context()
	store, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = store.Close() })
	if err = store.Migrate(ctx, schema...); err != nil {
		t.Fatal(err)
	}
	s := &Server{db: store, sessions: testValkey(t), statePrefix: random("test:") + ":", bus: new(webhookBus), localWebhook: url, webhookWake: make(mq.OutboxWake, 1)}
	s.http = s.webhookClient()
	t.Cleanup(s.http.CloseIdleConnections)
	d := sampleDestination()
	d.bot.WebhookUrl = url
	d.bot.TokenHash = "test"
	d.bot.Commands = []byte{}
	d.bot.Menu = []byte{}
	d.install.RecordKey = "inst"
	d.install.BotId = d.bot.Id
	d.install.Active = true
	d.install.Epoch = 1
	d.merchant.Id = 0
	id, err := store.Insert(ctx, d.merchant)
	if err != nil {
		t.Fatal(err)
	}
	d.merchant.Id = id.LastInsertID
	d.bot.MerchantId = d.merchant.Id
	for _, row := range []db.Model{d.bot, d.install} {
		if _, err = store.Insert(ctx, row); err != nil {
			t.Fatal(err)
		}
	}
	return s, d
}

func TestPublishMessageToWebhookMQ(t *testing.T) {
	s, d := webhookFixture(t, "https://example.invalid")
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "message"})
	bus := s.bus.(*webhookBus)
	ref := &msg.BotEvent{SenderId: 12, MsgId: 16, GroupId: d.install.GroupId}
	req := &pb.PublishMessageRequest{Kind: pb.PublishMessageRequest_NEW, Event: ref}
	publish := func(want int) {
		t.Helper()
		if _, err := s.PublishMessage(ctx, req); err != nil || len(bus.messages) != want {
			t.Fatalf("publish %v: err=%v, queued=%d want %d", req, err, len(bus.messages), want)
		}
	}
	publish(0) // Mention-only installation.
	req.MentionedUserIds = []int64{d.bot.UserId}
	publish(1) // No background worker is running.
	publish(1)
	m := bus.messages[0]
	k := digest(d.install.Id + "/message/16")
	if string(m.Payload) != k || m.Topic != webhookTopic || m.EventType != "message.mentioned" {
		t.Fatalf("unexpected MQ reference: %v", m)
	}
	v, err := db.First[model.Delivery](ctx, s.db, eq("record_key", k))
	if err != nil || v == nil || v.State != "queued" || v.MsgId != 16 || len(v.Payload) != 0 || v.EventId != m.EventId {
		t.Fatalf("delivery=%v, err=%v", v, err)
	}
	req.Kind = pb.PublishMessageRequest_REVOKED
	publish(1) // Not delivered yet. The consumer will check visibility.
	if _, err := s.db.Update(ctx, v, db.Set{"state": "sent", "attempts": int64(1)}, eq("record_key", k)); err != nil {
		t.Fatal(err)
	}
	publish(2)
	publish(2)
	if bus.messages[1].EventType != "message.revoked" {
		t.Fatal(bus.messages[1])
	}
	a, err := s.accessStream(s.replyToken(d.bot, ref.SenderId, m.EventId), "", d.bot.TokenHash, d.bot.Id)
	if err != nil {
		t.Fatal(err)
	}
	if err = s.acquire(ctx, a); err == nil {
		t.Fatal("reply not revoked")
	}
}

func TestPublishMessagePrivateMQRecovery(t *testing.T) {
	s, d := webhookFixture(t, "https://example.invalid")
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "message"})
	bus := s.bus.(*webhookBus)
	if _, err := s.db.Update(ctx, d.install, db.Set{"group_id": "", "target_id": int64(12), "mode": int64(pb.ReceiveMode_ALL)}, eq("id", d.install.Id)); err != nil {
		t.Fatal(err)
	}
	req := &pb.PublishMessageRequest{Kind: pb.PublishMessageRequest_NEW, Event: &msg.BotEvent{SenderId: 12, PeerId: 99, MsgId: 16}}
	if _, err := s.PublishMessage(ctx, req); err != nil || len(bus.messages) != 0 {
		t.Fatalf("published a private message to the wrong bot: %v", err)
	}
	req.Event.PeerId = d.bot.UserId
	bus.publishErr = errors.New("lost MQ response")
	if _, err := s.PublishMessage(ctx, req); !errors.Is(err, bus.publishErr) || len(bus.messages) != 1 {
		t.Fatalf("missing publish failure: %v", err)
	}
	bus.publishErr = nil
	m := bus.messages[0]
	if len(s.webhookWake) != 1 {
		t.Fatal("missing failure wakeup")
	}
	if next, err := s.recoverWebhooks(ctx); err != nil || !next.After(time.Now()) || len(bus.messages) != 1 {
		t.Fatalf("expected deferred recovery at the direct publisher lease: %v %v", next, err)
	}
	if _, err := s.db.Update(ctx, &model.Delivery{}, db.Set{"due_at_ms": int64(0)}, eq("event_id", m.EventId)); err != nil {
		t.Fatal(err)
	}
	if _, err := s.publishWebhooks(ctx); err != nil || len(bus.messages) != 2 || bus.messages[1].EventId != m.EventId {
		t.Fatalf("recovery failed to reuse the original event ID: %v, %v", err, bus.messages)
	}
	if next, err := s.recoverWebhooks(ctx); err != nil || !next.IsZero() || len(bus.messages) != 2 {
		t.Fatalf("unexpected work after confirmation: %v %v", next, err)
	}
	if _, err := s.db.Update(ctx, &model.Delivery{}, db.Set{"state": "sending", "due_at_ms": nowMS() - 1, "attempts": int64(1)}, eq("event_id", m.EventId)); err != nil {
		t.Fatal(err)
	}
	if next, err := s.recoverWebhooks(ctx); err != nil || next.IsZero() {
		t.Fatal("failed to recover interrupted POST", err)
	}
	v, err := db.First[model.Delivery](ctx, s.db, eq("event_id", m.EventId))
	if err != nil || v.State != "dropped" || len(bus.messages) != 2 {
		t.Fatal("replayed interrupted POST", v, err)
	}
}

func TestWebhookPostOnceAndAdvance(t *testing.T) {
	var posts atomic.Int32
	var status atomic.Int32
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		posts.Add(1)
		if r.Method != "POST" || r.Header.Get("X-AirIM-Signature") == "" {
			t.Error("unsigned webhook")
		}
		_, _ = io.Copy(io.Discard, r.Body)
		if status.Load() == 0 {
			// The merchant received the POST but never acknowledged it.
			<-r.Context().Done()
			return
		}
		w.WriteHeader(int(status.Load()))
	}))
	defer server.Close()
	s, d := webhookFixture(t, server.URL)
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "mq"})
	bus := s.bus.(*webhookBus)
	consume := func(m *mqpb.Message) {
		t.Helper()
		req := &mqpb.DeliveryRequest{SubscriptionId: webhookSubscription, Message: m}
		res, err := s.HandleWebhook(ctx, req)
		if err != nil || res.GetStatus() == nil || res.Status.Code != 0 || res.Retryable {
			t.Fatalf("expected ACK: %v %v", res, err)
		}
	}
	rollback := errors.New("rollback")
	err := s.deliveryTx(ctx, func(tx *db.Tx) error {
		if err := s.lifecycle(ctx, tx, d.bot, d.merchant, d.install, "installation.created"); err != nil {
			return err
		}
		return rollback
	})
	if !errors.Is(err, rollback) || len(s.webhookWake) > 0 {
		t.Fatal("publishing before commit", err)
	}
	for j, code := range []int32{429, 500, 400, 0, 204, 202, 200} {
		status.Store(code)
		s.http.Timeout = 0
		if code == 0 {
			s.http.Timeout = 200 * time.Millisecond
		}
		d.install.Epoch = int64(j) + 1
		if _, err = s.db.Update(ctx, d.install, db.Set{"epoch": d.install.Epoch}, eq("id", d.install.Id)); err != nil {
			t.Fatal(err)
		}
		enqueueUpdate := func(tx *db.Tx) error {
			return s.lifecycle(ctx, tx, d.bot, d.merchant, d.install, "installation.updated")
		}
		if err = s.deliveryTx(ctx, enqueueUpdate); err != nil {
			t.Fatal(err)
		}
		if j == 0 {
			bus.beforeResult = consume
		} else {
			bus.beforeResult = nil
		}
		if _, err = s.publishWebhooks(ctx); err != nil || len(bus.messages) != j+1 {
			t.Fatalf("publish: %d, %v", len(bus.messages), err)
		}
		m := bus.messages[j]
		consume(m)
		consume(m)
		want := "sent"
		if code == 0 || code >= 400 {
			want = "dropped"
		}
		v, err := db.First[model.Delivery](ctx, s.db, eq("record_key", string(m.Payload)))
		if err != nil || v == nil || v.State != want || v.Attempts != 1 || posts.Load() != int32(j+1) {
			t.Fatalf("HTTP %d: %v %v, POST count %d", code, v, err, posts.Load())
		}
		if want == "dropped" {
			_, err = s.AdminRetryDelivery(rpc.WithHeaders(ctx, rpc.Headers{FromService: "admin"}), &pb.AdminRequest{BotId: v.BotId, EventId: v.EventId})
			if err == nil {
				t.Fatal("discarded event could be replayed")
			}
		}
		if err = s.deliveryTx(ctx, enqueueUpdate); err != nil {
			t.Fatal(err)
		}
		if _, err = s.publishWebhooks(ctx); err != nil || len(bus.messages) != j+1 {
			t.Fatal("republished terminal event", err)
		}
	}
}
