package main

import (
	"context"
	"errors"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/config"
	kvclient "github.com/nyan233/airim/infra/service/metakv/client"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
)

// The process-wide RPC discovery cache reads a service's port once. Reuse
// its address when the suite runs multiple times in the same test binary.
var loopbackAddress = sync.OnceValues(func() (*net.TCPAddr, error) {
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return nil, err
	}
	return listener.Addr().(*net.TCPAddr), listener.Close()
})

func metaKVLoopback(t *testing.T) (*Server, string) {
	t.Helper()
	dir := t.TempDir()
	server, err := openServer(dir)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = server.db.Close() })
	addr, err := loopbackAddress()
	if err != nil {
		t.Fatal(err)
	}
	registry := filepath.Join(dir, "services.json")
	if err := os.WriteFile(registry, fmt.Appendf(nil, `[{"service":"metakv","ports":[{"kind":"rpc","port":%d}]}]`, addr.Port), 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("AIRIM_SERVICES_FILE", registry)
	t.Setenv("AIRIM_BIND_HOST", "127.0.0.1")
	t.Setenv("AIRIM_METAKV_HOST", "127.0.0.1")
	t.Setenv("AIRIM_DISCOVERY_MODE", "local")
	t.Setenv("AIRIM_METAKV_RPC_ADDRS", "")
	return server, addr.String()
}

func startMetaKVRPC(t *testing.T, parent context.Context, server *Server, addr string) func() {
	t.Helper()
	ctx, stop := context.WithCancel(parent)
	done := make(chan error, 1)
	go func() { done <- serve(ctx, server) }()
	shutdown := sync.OnceFunc(func() {
		stop()
		select {
		case err := <-done:
			if err != nil {
				t.Error(err)
			}
		case <-time.After(5 * time.Second):
			t.Error("metakv did not drain its streams")
		}
	})
	t.Cleanup(shutdown)
	client := kvclient.NewClient(addr)
	for {
		if _, err := client.Get(ctx, &pb.GetRequest{Key: "ready"}); err == nil {
			return shutdown
		}
		if ctx.Err() != nil {
			t.Fatalf("metakv did not start: %v", ctx.Err())
		}
		time.Sleep(10 * time.Millisecond)
	}
}

func TestConfigReloadThroughMetaKVRPC(t *testing.T) {
	server, addr := metaKVLoopback(t)
	ctx, stop := context.WithTimeout(t.Context(), 30*time.Second)
	defer stop()
	startMetaKVRPC(t, ctx, server, addr)
	const path = "config/example/limits"
	client := kvclient.NewClient(addr)

	type settings struct {
		Limit int `json:"limit"`
	}
	gate := make(chan struct{})
	compacted := make(chan struct{}, 1)
	rejected := make(chan struct{}, 1)
	watchCtx, cancelWatch := context.WithCancel(ctx)
	defer cancelWatch()
	cfg, err := config.NewJsonConfig(watchCtx, "example", "limits", config.Options[settings]{
		OnError: func(err error) {
			if errors.Is(err, kvclient.ErrCompacted) {
				compacted <- struct{}{}
			} else {
				rejected <- struct{}{}
				// Hold the callback so subsequent writes compact its cursor.
				select {
				case <-gate:
				case <-ctx.Done():
				}
			}
		},
	})
	if err != nil {
		t.Fatal(err)
	}
	if cfg.Load().Present {
		t.Fatal("missing key should have a missing snapshot")
	}
	put := func(value string) uint64 {
		t.Helper()
		r, err := client.Put(ctx, &pb.PutRequest{Key: path, Value: []byte(value)})
		if err != nil {
			t.Fatal(err)
		}
		return r.Version
	}
	waitSnapshot := func(version uint64, present bool, limit int) {
		t.Helper()
		want := config.Snapshot[settings]{Value: settings{limit}, Present: present, Version: version}
		for ctx.Err() == nil {
			if cfg.Load() == want {
				return
			}
			time.Sleep(10 * time.Millisecond)
		}
		t.Fatalf("snapshot = %+v, want %+v", cfg.Load(), want)
	}
	// Exercise a full-size document, larger than both a DATA frame and the
	// stream's receive window. Validation must see only the complete object.
	const document = `{"limit":10}`
	version := put(strings.Repeat(" ", config.MaxDocumentBytes-len(document)) + document)
	waitSnapshot(version, true, 10)
	if server.watchStreams.Load() != 1 || len(server.watchSlots) != 0 {
		t.Fatal("config did not use the streaming watch")
	}
	put(`{"limit":"invalid"}`)
	select {
	case <-rejected:
	case <-ctx.Done():
		t.Fatal("watch did not reject invalid typed JSON")
	}
	if cfg.Load().Version != version {
		t.Fatal("invalid JSON replaced the valid snapshot")
	}
	// A stream can already have frames in flight and a read batch in hand.
	for range 2 * historyLimit {
		put(`{"limit":15}`)
	}
	version = put(`{"limit":20}`)
	close(gate)
	select {
	case <-compacted:
	case <-ctx.Done():
		t.Fatal("watch did not report compaction")
	}
	waitSnapshot(version, true, 20)
	deleted, err := client.Delete(ctx, &pb.DeleteRequest{Key: path})
	if err != nil {
		t.Fatal(err)
	}
	waitSnapshot(deleted.Version, false, 0)
	waitSnapshot(put(`{"limit":30}`), true, 30)
	cancelWatch()
	for server.watchStreams.Load() != 0 && ctx.Err() == nil {
		time.Sleep(time.Millisecond)
	}
	server.mu.Lock()
	defer server.mu.Unlock()
	if len(server.signals) != 0 || server.watchStreams.Load() != 0 {
		t.Fatal("canceling config left a watch registered")
	}
}
