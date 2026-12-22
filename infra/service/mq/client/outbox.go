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

func (w OutboxWake) Run(ctx context.Context, name string, flush func(context.Context) (bool, error)) {
	tick := time.NewTicker(5 * time.Second)
	defer tick.Stop()
	for ctx.Err() == nil {
		more, err := flush(ctx)
		if err != nil {
			slog.WarnContext(ctx, "publish outbox", "name", name, "error", err)
			select {
			case <-ctx.Done():
				return
			case <-time.After(time.Second):
			}
			continue
		}
		if more {
			continue
		}
		select {
		case <-ctx.Done():
			return
		case <-w:
		case <-tick.C:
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
