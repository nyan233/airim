package main

import (
	"context"
	"errors"
	"log/slog"
	"os"
	"time"

	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
)

func (s *Server) sweep(ctx context.Context, expired bool) error {
	now := s.now().Unix()
	var cursor position
	for ctx.Err() == nil {
		ids, e := s.repo.due(ctx, expired, now, cursor)
		if e != nil {
			return e
		}
		for _, item := range ids {
			cursor = item
			id := item.ID
			m, e := s.repo.find(ctx, id, "")
			if e != nil {
				return e
			}
			if m == nil || m.NextCheck > now {
				continue
			}
			if expired {
				if m.State != "uploading" || m.Deadline > now || m.Uploaded >= m.Expected {
					continue
				}
			} else if m.NextCheck == 0 {
				continue
			}
			attempt, cancel := context.WithTimeout(ctx, 100*time.Second)
			e = s.advance(attempt, m)
			cancel()
			if e != nil && !errors.Is(e, errChanged) {
				s.stats.failures.WithLabelValues("advance").Inc()
				slog.WarnContext(ctx, "storage operation will retry", "upload_id", id)
			}
		}
		if len(ids) < 100 {
			return nil
		}
	}
	return ctx.Err()
}

func (s *Server) runJobs(ctx context.Context) {
	for _, expired := range []bool{true, false} {
		go func() {
			for ctx.Err() == nil {
				job := "repair"
				if expired {
					job = "expire"
				}
				err := s.sweep(ctx, expired)
				s.stats.job(job, err)
				if err != nil && ctx.Err() == nil {
					slog.WarnContext(ctx, "storage job failed", "expiration", expired)
				}
				delay := 10 * time.Second
				if expired {
					delay = time.Until(time.Now().UTC().Truncate(sweepInterval).Add(sweepInterval))
				}
				select {
				case <-ctx.Done():
					return
				case <-time.After(delay):
				}
			}
		}()
	}
}

func (p postgres) publish(ctx context.Context, bus *mq.Client) error {
	rows, err := p.db.QueryRaw(ctx, "SELECT event_id,upload_id,kind,created_at FROM storage_upload_outbox ORDER BY created_at LIMIT 100")
	if err != nil {
		return err
	}
	for _, r := range rows.Rows {
		v := r.Values
		id, upload, kind := v[0].GetTextValue(), v[1].GetTextValue(), v[2].GetTextValue()
		msg := &mqpb.Message{Topic: "storage.uploads", EventId: id, EventType: kind, SchemaVersion: 1, PartitionKey: upload, CreatedAtMs: v[3].GetIntegerValue() * 1000, Payload: []byte(upload)}
		if _, err = bus.Publish(ctx, &mqpb.PublishRequest{Message: msg}); err != nil {
			return err
		}
		if _, err = p.db.Raw(ctx, "DELETE FROM storage_upload_outbox WHERE event_id=?", id); err != nil {
			return err
		}
	}
	return nil
}
func (p postgres) outbox(ctx context.Context, stats *storageMetrics) {
	bus := mq.NewClient(os.Getenv("AIRIM_MQ_ADDR"))
	for ctx.Err() == nil {
		delay := time.Second
		err := p.publish(ctx, bus)
		stats.job("outbox", err)
		if err != nil {
			delay = 10 * time.Second
			slog.WarnContext(ctx, "storage event delivery deferred")
		}
		select {
		case <-ctx.Done():
			return
		case <-time.After(delay):
		}
	}
}
