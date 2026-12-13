package main

import (
	"fmt"
	"os"
	"sync"
	"sync/atomic"
	"testing"
	"time"
)

// Run against an isolated Valkey with AIRIM_GATEWAY_TEST_VALKEY_ADDR.
func TestValkeyLimiter(t *testing.T) {
	address := os.Getenv("AIRIM_GATEWAY_TEST_VALKEY_ADDR")
	if address == "" {
		t.Skip("set AIRIM_GATEWAY_TEST_VALKEY_ADDR for shared-store integration")
	}
	open := func() *valkeyLimiter {
		t.Helper()
		maxPassword := os.Getenv("AIRIM_GATEWAY_TEST_VALKEY_PASSWORD")
		limiter, err := newValkeyLimiter(address, maxPassword)
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(limiter.client.Close)
		return limiter
	}
	a, b := open(), open()
	route := fmt.Sprintf("test/Method%d", time.Now().UnixNano())
	record := routeRecord{Version: 1, Spec: methodSpec{Default: quota{Rate: 1, Burst: 4}}}
	var allowed atomic.Int32
	var requests sync.WaitGroup
	for i := range 20 {
		requests.Add(1)
		go func() {
			defer requests.Done()
			instance := a
			if i%2 == 0 {
				instance = b
			}
			wait, err := instance.take(t.Context(), route, "user:4", record)
			if err != nil {
				t.Error(err)
				return
			}
			if wait == 0 {
				allowed.Add(1)
			}
		}()
	}
	requests.Wait()
	if got := allowed.Load(); got != 4 {
		t.Fatalf("two instances permitted %d with shared burst 4", got)
	}
	if wait, err := a.take(t.Context(), route, "user:5", record); wait != 0 || err != nil {
		t.Fatalf("different identity consumed existing bucket: %v %v", wait, err)
	}

	downgraded := routeRecord{Version: 2, Spec: methodSpec{Default: quota{Rate: 1, Burst: 1}}}
	if wait, err := b.take(t.Context(), route, "user:5", downgraded); wait != 0 || err != nil {
		t.Fatalf("new version should clamp existing tokens and allow one: %v %v", wait, err)
	}
	if wait, err := a.take(t.Context(), route, "user:5", record); wait <= 0 || err != nil {
		t.Fatalf("stale version should not restore old burst: %v %v", wait, err)
	}
	time.Sleep(1100 * time.Millisecond)
	if wait, err := b.take(t.Context(), route, "user:5", downgraded); wait != 0 || err != nil {
		t.Fatalf("expected capacity recovery after idle: %v %v", wait, err)
	}
	b.client.Close()
	if _, err := b.take(t.Context(), route, "user:5", downgraded); err == nil {
		t.Fatal("closed Valkey connection allowed a request")
	}
}
