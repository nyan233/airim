package main

import (
	"bytes"
	"context"
	"errors"
	"testing"
	"time"

	kvclient "github.com/nyan233/airim/infra/service/metakv/client"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
)

func TestWatchStreamReconnect(t *testing.T) {
	server, addr := metaKVLoopback(t)
	ctx, cancel := context.WithTimeout(t.Context(), 20*time.Second)
	defer cancel()
	stop := startMetaKVRPC(t, ctx, server, addr)
	const key = "restart"
	put := func(value []byte) {
		t.Helper()
		if _, err := server.Put(ctx, &pb.PutRequest{Key: key, Value: value}); err != nil {
			t.Fatal(err)
		}
	}
	put([]byte("before"))
	done := make(chan error, 2)
	events := make([]chan *pb.Event, 2)
	for i, scheme := range []string{"pb", "json"} {
		client := kvclient.NewClient(addr, kvclient.WithCodec(scheme))
		events[i] = make(chan *pb.Event, 4)
		go func() {
			done <- client.Subscribe(ctx, key, 0, func(event *pb.Event) error {
				select {
				case events[i] <- event:
					return nil
				case <-ctx.Done():
					return ctx.Err()
				}
			})
		}()
	}
	expect := func(version uint64, deleted bool, value []byte) {
		t.Helper()
		for i, ch := range events {
			select {
			case event := <-ch:
				if event.Version != version || event.Deleted != deleted || !bytes.Equal(event.Value, value) {
					t.Fatalf("receiver %d got v%d deleted=%t len=%d, want v%d deleted=%t len=%d", i, event.Version, event.Deleted, len(event.Value), version, deleted, len(value))
				}
			case err := <-done:
				t.Fatalf("subscription ended early: %v", err)
			case <-ctx.Done():
				t.Fatalf("receiver %d timed out waiting for v%d", i, version)
			}
		}
	}
	expect(1, false, []byte("before"))
	stop()
	// Simulate commits made while both clients are disconnected. Cover
	// deletion, multiple batches of empty puts and a fragmented binary value.
	if _, err := server.Delete(ctx, &pb.DeleteRequest{Key: key}); err != nil {
		t.Fatal(err)
	}
	for range batchLimit {
		put(nil)
	}
	large := bytes.Repeat([]byte{0, 0xfe, 0xff, 0x80, 1}, watchChunkBytes+1)
	put(large)
	startMetaKVRPC(t, ctx, server, addr)
	expect(2, true, nil)
	for i := range batchLimit {
		expect(3+uint64(i), false, nil)
	}
	expect(3+batchLimit, false, large)
	put([]byte("live"))
	expect(4+batchLimit, false, []byte("live"))
	cancel()
	for range events {
		select {
		case err := <-done:
			if !errors.Is(err, context.Canceled) {
				t.Fatalf("canceled watch: %v", err)
			}
		case <-time.After(2 * time.Second):
			t.Fatal("receiver did not stop on cancel")
		}
	}
}

func TestWatchStreamShutdownWithStalledReader(t *testing.T) {
	server, addr := metaKVLoopback(t)
	ctx, cancel := context.WithTimeout(t.Context(), 15*time.Second)
	defer cancel()
	stop := startMetaKVRPC(t, ctx, server, addr)
	const key = "slow"
	if _, err := server.Put(ctx, &pb.PutRequest{Key: key, Value: make([]byte, 1<<20)}); err != nil {
		t.Fatal(err)
	}
	receiver, err := kvclient.NewClient(addr).WatchStream(ctx, &pb.WatchRequest{Key: key})
	if err != nil {
		t.Fatal(err)
	}
	defer receiver.Close()
	if _, err := receiver.Recv(); err != nil {
		t.Fatal(err)
	}
	// Leave the reader open without returning any more flow-control credit.
	stop()
	if server.watchStreams.Load() != 0 {
		t.Fatal("server returned while a stream handler was still running")
	}
}
