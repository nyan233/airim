package client

import (
	"context"
	"errors"
	"io"
	"slices"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/service/metakv/client/pb"
)

func TestSubscribeResumesFromLastDeliveredVersion(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	var cursors, delivered []uint64
	poll := func(ctx context.Context, req *pb.WatchRequest) (*pb.WatchResponse, error) {
		cursors = append(cursors, req.AfterVersion)
		deadline, ok := ctx.Deadline()
		if !ok || time.Until(deadline) <= 0 {
			t.Fatal("watch request has no active deadline")
		}
		switch len(cursors) {
		case 1:
			return &pb.WatchResponse{Events: []*pb.Event{{Version: 11}}}, nil
		case 2:
			return nil, io.EOF
		case 3:
			return &pb.WatchResponse{Events: []*pb.Event{{Version: 11}, {Version: 12}}}, nil
		default:
			return &pb.WatchResponse{CompactedBefore: 15}, nil
		}
	}
	err := subscribe(ctx, poll, "key", 10, func(event *pb.Event) error {
		delivered = append(delivered, event.Version)
		return nil
	})
	if !errors.Is(err, ErrCompacted) || !slices.Equal(delivered, []uint64{11, 12}) ||
		!slices.Equal(cursors, []uint64{10, 11, 11, 12}) {
		t.Fatalf("subscriptions: delivered %v, cursors %v, err %v", delivered, cursors, err)
	}
}
