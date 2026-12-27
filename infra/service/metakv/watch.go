package main

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
)

// Leave room for the frame envelope and base64 expansion with WithCodec("json")
// under LittleRPC's 32 KiB DATA limit.
const watchChunkBytes = 16 << 10

func (s *Server) WatchStream(ctx context.Context, req *pb.WatchRequest, send func(*pb.WatchFrame) error) error {
	key := req.GetKey()
	if err := validateKey(key); err != nil {
		return send(&pb.WatchFrame{Status: rpc.PublicError(ctx, ServiceName, err).Status()})
	}
	// LittleRPC admits streams separately from the unary execution pool.
	s.watchStreams.Add(1)
	defer s.watchStreams.Add(-1)
	entry, release := s.observe(key)
	defer release()
	after := req.AfterVersion
	for ctx.Err() == nil {
		changed := s.changed(entry)
		batch, err := s.eventsAfter(ctx, key, after)
		if ctx.Err() != nil {
			return nil
		}
		if err != nil {
			return send(&pb.WatchFrame{Status: rpc.PublicError(ctx, ServiceName, err).Status()})
		}
		if batch.CompactedBefore != 0 {
			return send(&pb.WatchFrame{CompactedBefore: batch.CompactedBefore})
		}
		if len(batch.Events) == 0 {
			select {
			case <-changed:
				continue
			case <-ctx.Done():
				return nil
			}
		}
		// No read transaction or notification lock is held during flow control.
		for _, event := range batch.Events {
			if err := sendEvent(ctx, send, event); err != nil {
				return err
			}
			after = event.Version
		}
	}
	return nil
}

func sendEvent(ctx context.Context, send func(*pb.WatchFrame) error, event *pb.Event) error {
	size := len(event.Value)
	for offset := 0; ; offset += watchChunkBytes {
		if err := ctx.Err(); err != nil {
			return err
		}
		end := min(offset+watchChunkBytes, size)
		frame := &pb.WatchFrame{
			Event:     &pb.Event{Version: event.Version, Deleted: event.Deleted, Value: event.Value[offset:end]},
			ValueSize: uint32(size), Offset: uint32(offset),
		}
		if err := send(frame); err != nil || end == size {
			return err
		}
	}
}
