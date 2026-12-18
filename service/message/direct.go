package message

import (
	"context"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	db "github.com/nyan233/airim/infra/service/database/client"
)

const (
	directWorkers  = 16
	directCapacity = 2048
)

// A hint only tells a client what to sync. The message and its user's
// cursor are durable. Never retain request contexts or message bodies here.
type directHint struct {
	eventID, kind                  string
	userID, peerID, msgID, blockID int64
}

type directHints []directHint

// The database may rerun the callback after a conflict. Only hand off hints
// produced by the attempt that actually committed, including on an idempotent
// retry that finds the message already written and produces no new hints.
func (s *Server) writeWithHints(ctx context.Context, write func(*db.Tx, *directHints) error) error {
	var hints directHints
	err := s.db.Transact(ctx, false, func(tx *db.Tx) error {
		hints = hints[:0]
		return write(tx, &hints)
	})
	if err == nil {
		for _, hint := range hints {
			s.direct.submit(hint)
		}
	}
	return err
}

type directDelivery struct {
	jobs            chan directHint
	pending         atomic.Int64
	failed, dropped atomic.Uint64
}

// A slow or unavailable broker must not block a committed write. Clients
// reconcile from their sync cursors on reconnect and during normal use.
func (q *directDelivery) submit(hint directHint) {
	q.pending.Add(1)
	select {
	case q.jobs <- hint:
	default:
		q.pending.Add(-1)
		q.dropped.Add(1)
	}
}

func (q *directDelivery) start(ctx context.Context, deliver func(context.Context, directHint) error) {
	q.jobs = make(chan directHint, directCapacity)
	metrics.Register(ctx,
		metrics.Gauge("message_direct_pending", "Private hints queued or being sent.", func() float64 { return float64(q.pending.Load()) }),
		metrics.Counter("message_direct_dropped_total", "Private hints dropped on queue overflow.", func() float64 { return float64(q.dropped.Load()) }),
		metrics.Counter("message_direct_failed_total", "Private hints whose delivery returned an error.", func() float64 { return float64(q.failed.Load()) }),
	)
	for range directWorkers {
		go func() {
			for ctx.Err() == nil {
				select {
				case <-ctx.Done():
					return
				case hint := <-q.jobs:
					attempt, cancel := context.WithTimeout(ctx, 5*time.Second)
					err := deliver(attempt, hint)
					cancel()
					if err != nil {
						q.failed.Add(1)
					}
					q.pending.Add(-1)
				}
			}
		}()
	}
}
