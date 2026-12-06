package client

import (
	"context"
	"errors"
	"fmt"
	"io"
	"net"
	"time"

	"github.com/nyan233/airim/infra/service/metakv/client/pb"
	rpcerror "github.com/nyan233/littlerpc/core/protocol/error"
)

var ErrCompacted = errors.New("metakv watch history compacted")

// Subscribe delivers events in order after the supplied version. It resumes
// after transient failures and stops on a callback error or context cancellation.
func (c *Client) Subscribe(ctx context.Context, key string, after uint64, receive func(*pb.Event) error) error {
	if key == "" || receive == nil {
		return errors.New("watch requires a key and event callback")
	}
	return subscribe(ctx, c.Watch, key, after, receive)
}

func subscribe(ctx context.Context, poll func(context.Context, *pb.WatchRequest) (*pb.WatchResponse, error), key string, after uint64, receive func(*pb.Event) error) error {
	const pollWait = 15 * time.Second
	const initialBackoff = 50 * time.Millisecond
	backoff := initialBackoff

	for ctx.Err() == nil {
		request := &pb.WatchRequest{Key: key, AfterVersion: after, MaxWaitMs: uint32(pollWait.Milliseconds())}
		pollCtx, cancel := context.WithTimeout(ctx, pollWait+5*time.Second)
		response, err := poll(pollCtx, request)
		cancel()
		if ctx.Err() != nil {
			return ctx.Err()
		}
		if err != nil && !retryable(err) {
			return err
		}
		if err != nil || response.Busy {
			timer := time.NewTimer(backoff)
			select {
			case <-timer.C:
			case <-ctx.Done():
				timer.Stop()
				return ctx.Err()
			}
			backoff = min(2*backoff, 2*time.Second)
			continue
		}
		backoff = initialBackoff
		if response.CompactedBefore != 0 {
			return fmt.Errorf("%w for %q: first available version is %d", ErrCompacted, key, response.CompactedBefore)
		}
		for _, event := range response.Events {
			if ctx.Err() != nil {
				return ctx.Err()
			}
			version := event.GetVersion()
			if version <= after {
				continue
			}
			if version != after+1 {
				return fmt.Errorf("metakv watch for %q expected version %d, got %d", key, after+1, version)
			}
			if err := receive(event); err != nil {
				return err
			}
			after = version
		}
	}
	return ctx.Err()
}

func retryable(err error) bool {
	var descriptor rpcerror.LErrorDesc
	if errors.As(err, &descriptor) {
		return descriptor.Code() == rpcerror.ConnectionErr
	}
	var network net.Error
	return errors.As(err, &network) || errors.Is(err, context.DeadlineExceeded) ||
		errors.Is(err, io.EOF) || errors.Is(err, io.ErrUnexpectedEOF)
}
