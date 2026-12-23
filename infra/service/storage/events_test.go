package main

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	storage "github.com/nyan233/airim/infra/service/storage/client"
)

type uploadBus struct {
	events []*mqpb.Message
	fail   bool
}

func (b *uploadBus) CreateTopic(_ context.Context, req *mqpb.AdminRequest) (*mqpb.AdminResponse, error) {
	if req.GetTopicConfig().GetName() != storage.UploadTopic {
		return nil, errors.New("unexpected topic")
	}
	return &mqpb.AdminResponse{}, nil
}
func (b *uploadBus) PublishBatch(_ context.Context, req *mqpb.PublishBatchRequest) (*mqpb.PublishBatchResponse, error) {
	b.events = append(b.events, req.Messages...)
	if b.fail {
		return nil, errors.New("lost receipt")
	}
	out := new(mqpb.PublishBatchResponse)
	for _, m := range req.Messages {
		out.Results = append(out.Results, &mqpb.PublishResponse{Location: &mqpb.Location{Topic: m.Topic}})
	}
	return out, nil
}

func TestUploadNotificationRecovery(t *testing.T) {
	dbtest.Isolate(t)
	ctx := t.Context()
	orm, err := database.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	bus := &uploadBus{fail: true}
	repo := newPostgres(orm, bus)
	if err = repo.init(ctx); err != nil {
		t.Fatal(err)
	}
	s, _, now := testServer(t, repo)
	g := apply(t, s, "expired-001", 3)
	stale, err := repo.find(ctx, g.UploadId, "")
	if err != nil {
		t.Fatal(err)
	}
	*now = now.Add(25 * time.Hour)
	if err = s.sweep(ctx, true); err != nil {
		t.Fatal(err)
	}
	if len(bus.events) != 1 || len(repo.wake) != 1 {
		t.Fatal("missing direct event or recovery wake", bus.events)
	}
	first := bus.events[0]
	if first.Topic != storage.UploadTopic || first.EventType != "storage.upload_expired" || first.EventId != first.EventType+"-"+g.UploadId || string(first.Payload) != g.UploadId || first.PartitionKey != g.UploadId || first.SchemaVersion != 1 {
		t.Fatal(first)
	}
	if err = repo.save(ctx, stale, "storage.uploaded"); !errors.Is(err, errChanged) || len(bus.events) != 1 {
		t.Fatal("stale revision emitted an event", err)
	}
	bus.fail = false
	if _, err := repo.replayUploads(ctx); err != nil || len(bus.events) != 2 || bus.events[1].EventId != first.EventId {
		t.Fatal("retry lost the original event", err, bus.events)
	}
	if more, err := repo.replayUploads(ctx); err != nil || more || len(bus.events) != 2 {
		t.Fatal("replayed acknowledged event", err)
	}
	for _, scope := range []string{"admin", "im"} {
		m := &manifest{ID: randomID(), Request: randomID(), Scope: scope, Purpose: "thumbnail", State: "uploading"}
		if scope == "admin" {
			m.Purpose = "file"
		}
		if err = repo.create(ctx, m); err != nil {
			t.Fatal(err)
		}
		m.State = "confirmed"
		if err = repo.save(ctx, m, "storage.uploaded"); err != nil {
			t.Fatal(err)
		}
	}
	if len(bus.events) != 2 {
		t.Fatal("non-media event escaped")
	}
}
