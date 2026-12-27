package client

import (
	"context"
	"errors"
	"fmt"
	"io"
	"net"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
	rpcerror "github.com/nyan233/littlerpc/core/protocol/error"
	"github.com/nyan233/littlerpc/core/stream"
)

var ErrCompacted = errors.New("metakv watch history compacted")

// Subscribe delivers events in order after the supplied version. It resumes
// after transient failures and stops on a callback error or context cancellation.
func (c *Client) Subscribe(ctx context.Context, key string, after uint64, receive func(*pb.Event) error) error {
	if key == "" || receive == nil {
		return errors.New("watch requires a key and event callback")
	}
	return subscribe(ctx, c.WatchStream, key, after, receive)
}

type watchReceiver interface {
	Recv() (*pb.WatchFrame, error)
	Close() error
}

func subscribe[S watchReceiver](ctx context.Context, open func(context.Context, *pb.WatchRequest) (S, error), key string, after uint64, receive func(*pb.Event) error) error {
	const initialBackoff = 50 * time.Millisecond
	backoff := initialBackoff
	for ctx.Err() == nil {
		request := &pb.WatchRequest{Key: key, AfterVersion: after}
		s, err := open(ctx, request)
		if err == nil {
			after, err = consume(ctx, s, key, after, receive)
			if err != nil {
				return err
			}
			if after != request.AfterVersion {
				backoff = initialBackoff
			}
		} else if ctx.Err() == nil && !retryable(err) {
			return err
		}
		timer := time.NewTimer(backoff)
		select {
		case <-timer.C:
		case <-ctx.Done():
			timer.Stop()
			return ctx.Err()
		}
		backoff = min(2*backoff, 2*time.Second)
	}
	return ctx.Err()
}

// A nil error requests a reconnect. Only transport failures may be retried,
// even when a callback happens to return a network error or io.EOF.
func consume(ctx context.Context, s watchReceiver, key string, after uint64, receive func(*pb.Event) error) (uint64, error) {
	defer s.Close()
	for ctx.Err() == nil {
		event, err := nextEvent(s, key)
		if ctx.Err() != nil {
			return after, ctx.Err()
		}
		if err != nil {
			if retryable(err) {
				return after, nil
			}
			return after, err
		}
		version := event.Version
		if version <= after {
			continue
		}
		if version != after+1 {
			return after, fmt.Errorf("metakv watch for %q expected version %d, got %d", key, after+1, version)
		}
		if err := receive(event); err != nil {
			return after, err
		}
		after = version
	}
	return after, ctx.Err()
}

func nextEvent(s watchReceiver, key string) (*pb.Event, error) {
	// The stored value includes a one-byte tombstone flag in sokv's 64 MiB limit.
	const maxValueSize = 64<<20 - 1
	var event *pb.Event
	var size uint32
	for {
		frame, err := s.Recv()
		if err != nil {
			return nil, err
		}
		if err := frame.GetStatus().RPCError(); err != nil {
			return nil, err
		}
		if first := frame.GetCompactedBefore(); first != 0 {
			return nil, fmt.Errorf("%w for %q: first available version is %d", ErrCompacted, key, first)
		}
		part := frame.GetEvent()
		if part.GetVersion() == 0 || frame.ValueSize > maxValueSize ||
			(part.Deleted && frame.ValueSize != 0) || (frame.ValueSize != 0 && len(part.Value) == 0) ||
			uint64(frame.Offset)+uint64(len(part.Value)) > uint64(frame.ValueSize) {
			return nil, fmt.Errorf("invalid metakv watch frame for %q", key)
		}
		if event == nil {
			size = frame.ValueSize
			if len(part.Value) == int(size) {
				return part, nil
			}
			event = &pb.Event{Version: part.Version, Value: make([]byte, 0, size)}
		}
		if part.Version != event.Version || frame.ValueSize != size || int(frame.Offset) != len(event.Value) {
			return nil, fmt.Errorf("inconsistent metakv watch fragments for %q at version %d", key, event.Version)
		}
		event.Value = append(event.Value, part.Value...)
		if len(event.Value) == int(size) {
			return event, nil
		}
	}
}

func retryable(err error) bool {
	if errors.Is(err, stream.ErrConnection) || errors.Is(err, stream.ErrStalled) ||
		errors.Is(err, stream.ErrLimit) || errors.Is(err, rpc.ErrNoNodes) {
		return true
	}
	var descriptor rpcerror.LErrorDesc
	if errors.As(err, &descriptor) {
		return descriptor.Code() == rpcerror.ConnectionErr
	}
	var network net.Error
	return errors.As(err, &network) || errors.Is(err, context.DeadlineExceeded) ||
		errors.Is(err, io.EOF) || errors.Is(err, io.ErrUnexpectedEOF)
}
