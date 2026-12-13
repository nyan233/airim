package rpc

import (
	"context"
	"errors"
	"testing"
	"time"
)

func TestGatewayMetadataRetriesAndRefreshes(t *testing.T) {
	ctx, cancel := context.WithCancel(t.Context())
	defer cancel()
	done := make(chan struct{})
	calls := 0
	go func() {
		defer close(done)
		publishGatewayMetadata(ctx, time.Millisecond, func(callCtx context.Context) error {
			calls++
			if _, ok := callCtx.Deadline(); !ok {
				t.Error("registration has no bounded deadline")
			}
			if calls == 1 {
				return errors.New("gateway not started")
			}
			if calls == 3 {
				cancel()
			}
			return nil
		})
	}()
	select {
	case <-done:
		if calls != 3 {
			t.Fatalf("registration calls = %d, want retry followed by refresh", calls)
		}
	case <-time.After(3 * time.Second):
		t.Fatal("metadata publisher did not retry, refresh, or stop")
	}
}

func TestGatewayMetadataCancellationStopsInflightCall(t *testing.T) {
	ctx, cancel := context.WithCancel(t.Context())
	defer cancel()
	started, done := make(chan struct{}), make(chan struct{})
	go func() {
		defer close(done)
		publishGatewayMetadata(ctx, time.Hour, func(callCtx context.Context) error {
			close(started)
			<-callCtx.Done()
			return callCtx.Err()
		})
	}()
	<-started
	cancel()
	select {
	case <-done:
	case <-time.After(time.Second):
		t.Fatal("in-flight metadata publication did not stop")
	}
}
