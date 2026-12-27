package client

import (
	"context"
	"errors"
	"io"
	"slices"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
	"github.com/nyan233/littlerpc/core/stream"
)

type testStream struct {
	frames []*pb.WatchFrame
	err    error
	closed bool
}

func (s *testStream) Recv() (*pb.WatchFrame, error) {
	if len(s.frames) == 0 {
		return nil, s.err
	}
	frame := s.frames[0]
	s.frames = s.frames[1:]
	return frame, nil
}

func (s *testStream) Close() error {
	s.closed = true
	return nil
}

func fragment(version uint64, size, offset uint32, value string) *pb.WatchFrame {
	return &pb.WatchFrame{Event: &pb.Event{Version: version, Value: []byte(value)}, ValueSize: size, Offset: offset}
}

func TestSubscribeResumesFromLastDeliveredVersion(t *testing.T) {
	ctx, cancel := context.WithTimeout(t.Context(), 3*time.Second)
	defer cancel()
	var cursors, delivered []uint64
	first := &testStream{frames: []*pb.WatchFrame{
		fragment(11, 1, 0, "a"), fragment(12, 1, 0, "b"), fragment(13, 4, 0, "ab"),
	}, err: stream.ErrConnection}
	last := &testStream{frames: []*pb.WatchFrame{
		fragment(12, 1, 0, "b"), fragment(13, 4, 0, "ab"), fragment(13, 4, 2, "cd"),
		{CompactedBefore: 15},
	}}
	open := func(ctx context.Context, req *pb.WatchRequest) (*testStream, error) {
		cursors = append(cursors, req.AfterVersion)
		if ctx.Err() != nil || req.Key != "key" || req.MaxWaitMs != 0 {
			t.Fatalf("invalid watch request %v, %v", req, ctx.Err())
		}
		switch len(cursors) {
		case 1:
			return first, nil
		case 2:
			if !first.closed {
				t.Fatal("previous receiver is still open")
			}
			return nil, stream.ErrLimit
		case 3:
			return &testStream{err: io.EOF}, nil
		default:
			return last, nil
		}
	}
	err := subscribe(ctx, open, "key", 10, func(event *pb.Event) error {
		if event.Version == 13 && string(event.Value) != "abcd" {
			t.Fatalf("partially delivered value: %q", event.Value)
		}
		delivered = append(delivered, event.Version)
		return nil
	})
	if !errors.Is(err, ErrCompacted) || !last.closed || !slices.Equal(delivered, []uint64{11, 12, 13}) ||
		!slices.Equal(cursors, []uint64{10, 12, 12, 12}) {
		t.Fatalf("subscriptions: delivered %v, cursors %v, err %v", delivered, cursors, err)
	}
}

func TestCallbackFailureDoesNotAdvanceOrRetry(t *testing.T) {
	s := &testStream{frames: []*pb.WatchFrame{fragment(3, 0, 0, ""), fragment(4, 0, 0, "")}}
	after, err := consume(t.Context(), s, "key", 2, func(*pb.Event) error { return io.EOF })
	if !errors.Is(err, io.EOF) || after != 2 || !s.closed || len(s.frames) != 1 {
		t.Fatalf("callback failed: cursor=%d, err=%v, receiver=%v", after, err, s)
	}
}

func TestWatchRejectsGapsAndMalformedFragments(t *testing.T) {
	for _, frames := range [][]*pb.WatchFrame{
		{fragment(2, 1, 0, "a")},
		{fragment(1, 3, 0, "a"), fragment(1, 3, 2, "b")},
		{fragment(1, 2, 0, "a"), fragment(2, 2, 1, "b")},
		{fragment(1, 1, 0, "ab")},
		{fragment(1, 1, 0, "")},
		{fragment(1, 1<<30, 0, "a")},
		{{Event: &pb.Event{Version: 1, Deleted: true, Value: []byte("a")}, ValueSize: 1}},
		{nil},
	} {
		s := &testStream{frames: frames, err: io.EOF}
		after, err := consume(t.Context(), s, "key", 0, func(*pb.Event) error {
			t.Fatalf("delivered invalid frames %v", frames)
			return nil
		})
		if err == nil || after != 0 || !s.closed {
			t.Fatalf("accepted invalid frames %v, cursor=%d, err=%v", frames, after, err)
		}
	}
}

func TestWatchStatusAndRetryClassification(t *testing.T) {
	status := &rpcerror.Status{Source: "metakv", Code: rpcerror.SystemError, Message: "read failed"}
	s := &testStream{frames: []*pb.WatchFrame{{Status: status}}}
	_, err := nextEvent(s, "key")
	var remote *rpc.RemoteError
	if !errors.As(err, &remote) || remote.Source != status.Source || remote.Code != status.Code || remote.Message != status.Message || retryable(err) {
		t.Fatalf("lost remote error: %v", err)
	}
	if !retryable(stream.ErrStalled) || !retryable(&rpc.DiscoveryError{Cause: rpc.ErrNoNodes}) ||
		retryable(stream.ErrTooLarge) || retryable(stream.ErrProtocol) {
		t.Fatal("unexpected retry classification")
	}
}
