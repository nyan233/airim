package contact

import (
	"context"
	"errors"
	"sync"
	"testing"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/contact/client/model"
)

type contactBus struct {
	mq.NotificationBus
	mu         sync.Mutex
	sent       []*mqpb.Message
	failSecond bool
}

func (b *contactBus) events() []*mqpb.Message {
	b.mu.Lock()
	defer b.mu.Unlock()
	return append([]*mqpb.Message(nil), b.sent...)
}
func (b *contactBus) PublishBatch(_ context.Context, r *mqpb.PublishBatchRequest) (*mqpb.PublishBatchResponse, error) {
	b.mu.Lock()
	defer b.mu.Unlock()
	out := new(mqpb.PublishBatchResponse)
	for i, m := range r.Messages {
		b.sent = append(b.sent, m)
		item := &mqpb.PublishResponse{Location: &mqpb.Location{Topic: m.Topic}}
		if b.failSecond && i == 1 {
			item.Location = nil
		}
		out.Results = append(out.Results, item)
	}
	return out, nil
}

func TestContactHandoffAfterCommit(t *testing.T) {
	dbtest.Isolate(t)
	ctx := t.Context()
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	bus := new(contactBus)
	s.notifications = mq.NewNotifications(bus, ServiceName, notificationEvent)
	mutate := func(row *model.Pair, now int64) (db.Set, error) { return apply(row, 1, now), nil }
	for range 2 {
		if _, err = s.change(ctx, 1, 2, "once", mutate); err != nil {
			t.Fatal(err)
		}
	}
	aborted := errors.New("abort")
	if _, err = s.change(ctx, 1, 3, "abort", func(*model.Pair, int64) (db.Set, error) { return nil, aborted }); !errors.Is(err, aborted) {
		t.Fatal(err)
	}
	var rows []model.Outbox
	if err = s.db.Select(ctx, &rows, db.Query{}); err != nil || len(rows) != 0 || len(bus.events()) != 2 {
		t.Fatal(err, rows, bus.events())
	}
	bus.failSecond = true
	if _, err = s.change(ctx, 1, 3, "partial", mutate); err != nil {
		t.Fatal(err)
	}
	if err = s.db.Select(ctx, &rows, db.Query{}); err != nil || len(rows) != 1 || rows[0].Id != bus.events()[3].EventId || rows[0].UserId != 3 {
		t.Fatal(err, rows)
	}
	for _, m := range bus.events() {
		if m.Topic != "contact.notifications.v1" || m.SchemaVersion != 1 || (m.EventType != "contact.changed" && m.EventType != "contact.requested") || m.PartitionKey == "" {
			t.Fatal(m)
		}
	}
}
