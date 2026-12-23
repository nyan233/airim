package client

import (
	"context"
	"errors"
	"log/slog"
	"time"

	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

// OutboxWake coalesces post-commit notifications. Only the owning service's
// table contains the actual events. Recovery also covers a lost wake on exit.
type OutboxWake chan struct{}

func (w OutboxWake) Notify() {
	select {
	case w <- struct{}{}:
	default:
	}
}

// Run drains on startup, then only on a commit or after a failed attempt.
func (w OutboxWake) Run(ctx context.Context, name string, flush func(context.Context) (bool, error)) {
	w.RunAt(ctx, name, func(ctx context.Context) (time.Time, error) {
		more, err := flush(ctx)
		if more {
			return time.Now(), err
		}
		return time.Time{}, err
	})
}

// RunAt drains once at startup, then waits for a commit, a known due record or
// a failed attempt. A zero deadline leaves no timer running while idle.
func (w OutboxWake) RunAt(ctx context.Context, name string, flush func(context.Context) (time.Time, error)) {
	for ctx.Err() == nil {
		next, err := flush(ctx)
		if err != nil {
			if ctx.Err() != nil {
				return
			}
			slog.WarnContext(ctx, "publish outbox", "name", name, "error", err)
			next = time.Now().Add(2 * time.Second)
		}
		if next.IsZero() {
			select {
			case <-ctx.Done():
				return
			case <-w:
			}
			continue
		}
		if !time.Now().Before(next) {
			continue
		}
		timer := time.NewTimer(time.Until(next))
		select {
		case <-ctx.Done():
			timer.Stop()
			return
		case <-w:
			timer.Stop()
		case <-timer.C:
		}
	}
}

type BatchPublisher interface {
	PublishBatch(context.Context, *pb.PublishBatchRequest) (*pb.PublishBatchResponse, error)
}

// PublishConfirmed returns the indexes of durable receipts, including
// duplicates. A partial failure must not discard the successful receipts.
func PublishConfirmed(ctx context.Context, bus BatchPublisher, messages []*pb.Message) ([]int, error) {
	attempt, cancel := context.WithTimeout(ctx, 5*time.Second)
	defer cancel()
	res, err := bus.PublishBatch(attempt, &pb.PublishBatchRequest{Messages: messages})
	if err != nil {
		return nil, err
	}
	if len(res.GetResults()) != len(messages) {
		return nil, errors.New("incomplete MQ batch response")
	}
	var confirmed []int
	for i, r := range res.Results {
		if e := r.RPCError(); e != nil {
			err = e
		} else if r.GetLocation() == nil || r.Location.Topic != messages[i].Topic {
			err = errors.New("missing or mismatched MQ publish location")
		} else {
			confirmed = append(confirmed, i)
		}
	}
	return confirmed, err
}
