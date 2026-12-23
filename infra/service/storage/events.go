package main

import (
	"context"
	"errors"
	"log/slog"
	"time"

	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	storage "github.com/nyan233/airim/infra/service/storage/client"
)

func uploadEvent(eventID, uploadID, kind string, created int64) *mqpb.Message {
	return &mqpb.Message{Topic: storage.UploadTopic, EventId: eventID, EventType: kind, SchemaVersion: 1,
		PartitionKey: uploadID, CreatedAtMs: created * 1000, Payload: []byte(uploadID)}
}

// A revision has already committed. A lost receipt must never cause the
// caller to repeat the object operation or mint a different download key.
func (p postgres) sendUpload(ctx context.Context, m *mqpb.Message) {
	ctx = context.WithoutCancel(ctx)
	if _, err := mq.PublishConfirmed(ctx, p.bus, []*mqpb.Message{m}); err == nil {
		return
	} else {
		slog.WarnContext(ctx, "deferred upload notification", "event_id", m.EventId, "error", err)
	}
	saved, cancel := context.WithTimeout(ctx, 3*time.Second)
	defer cancel()
	_, err := p.db.Raw(saved, "INSERT INTO storage_upload_outbox(event_id,upload_id,kind,created_at) VALUES(?,?,?,?) ON CONFLICT DO NOTHING", m.EventId, m.PartitionKey, m.EventType, m.CreatedAtMs/1000)
	if err != nil {
		slog.ErrorContext(ctx, "cannot persist unconfirmed upload notification", "event_id", m.EventId, "error", err)
	}
	p.wake.Notify()
}

func (p postgres) outbox(ctx context.Context, stats *storageMetrics) {
	ready := false
	p.wake.Run(ctx, storage.UploadTopic, func(ctx context.Context) (bool, error) {
		if !ready {
			if err := storage.EnsureUploadTopic(ctx, p.bus); err != nil {
				stats.job("outbox", err)
				return false, err
			}
			ready = true
		}
		more, err := p.replayUploads(ctx)
		stats.job("outbox", err)
		if err != nil {
			ready = false
		}
		return more, err
	})
}

// Drain pre-upgrade records and unconfirmed handoffs. An acknowledgement for
// one event is independent of other failures in the same batch.
func (p postgres) replayUploads(ctx context.Context) (bool, error) {
	rows, err := p.db.QueryRaw(ctx, "SELECT event_id,upload_id,kind,created_at FROM storage_upload_outbox ORDER BY created_at,event_id LIMIT 100")
	if err != nil || len(rows.Rows) == 0 {
		return false, err
	}
	events := make([]*mqpb.Message, 0, len(rows.Rows))
	for _, r := range rows.Rows {
		v := r.Values
		events = append(events, uploadEvent(v[0].GetTextValue(), v[1].GetTextValue(), v[2].GetTextValue(), v[3].GetIntegerValue()))
	}
	confirmed, err := mq.PublishConfirmed(ctx, p.bus, events)
	for _, i := range confirmed {
		_, e := p.db.Raw(ctx, "DELETE FROM storage_upload_outbox WHERE event_id=?", events[i].EventId)
		err = errors.Join(err, e)
	}
	return len(rows.Rows) == 100, err
}
