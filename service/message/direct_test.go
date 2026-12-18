package message

import (
	"context"
	"errors"
	"testing"
	"time"
)

func TestDirectWorkersBoundedAndNonBlocking(t *testing.T) {
	var q directDelivery
	entered := make(chan struct{}, directWorkers)
	release := make(chan struct{})
	q.start(t.Context(), func(ctx context.Context, hint directHint) error {
		if hint.kind == "slow" {
			entered <- struct{}{}
			select {
			case <-release:
			case <-ctx.Done():
				return ctx.Err()
			}
		}
		return errors.New("broker unavailable")
	})
	for range directWorkers {
		q.submit(directHint{kind: "slow"})
	}
	timeout := time.After(3 * time.Second)
	for range directWorkers {
		select {
		case <-entered:
		case <-timeout:
			t.Fatal("workers did not start")
		}
	}
	done := make(chan struct{})
	go func() {
		for range directCapacity + 1 {
			q.submit(directHint{})
		}
		close(done)
	}()
	select {
	case <-done:
	case <-timeout:
		t.Fatal("full queue held up the sender")
	}
	if q.dropped.Load() != 1 || q.pending.Load() != directWorkers+directCapacity {
		t.Fatalf("dropped %d, pending %d", q.dropped.Load(), q.pending.Load())
	}
	close(release)
	for q.pending.Load() != 0 {
		select {
		case <-timeout:
			t.Fatal("failed RPCs did not release workers")
		case <-time.After(time.Millisecond):
		}
	}
	if q.failed.Load() != directWorkers+directCapacity {
		t.Fatalf("failed RPC count %d", q.failed.Load())
	}
}

func TestDirectWorkerUsesServiceLifetime(t *testing.T) {
	ctx, stop := context.WithCancel(t.Context())
	defer stop()
	var q directDelivery
	active := make(chan context.Context, 1)
	q.start(ctx, func(attempt context.Context, _ directHint) error {
		active <- attempt
		<-attempt.Done()
		return attempt.Err()
	})
	q.submit(directHint{})
	select {
	case attempt := <-active:
		if _, ok := attempt.Deadline(); !ok {
			t.Fatal("no RPC deadline")
		}
		stop()
		select {
		case <-attempt.Done():
		case <-time.After(time.Second):
			t.Fatal("push outlived service cancellation")
		}
	case <-time.After(time.Second):
		t.Fatal("push did not start")
	}
}
