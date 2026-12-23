package main

import (
	"context"
	"errors"
	"log/slog"
	"time"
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
