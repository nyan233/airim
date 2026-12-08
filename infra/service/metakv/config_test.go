package main

import (
	"context"
	"errors"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/config"
	kvclient "github.com/nyan233/airim/infra/service/metakv/client"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
)

func TestConfigReloadThroughMetaKVRPC(t *testing.T) {
	dir := t.TempDir()
	server, err := openServer(dir)
	if err != nil {
		t.Fatal(err)
	}
	defer server.db.Close()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	port := listener.Addr().(*net.TCPAddr).Port
	addr := listener.Addr().String()
	_ = listener.Close()
	registry := filepath.Join(dir, "services.json")
	if err := os.WriteFile(registry, fmt.Appendf(nil, `[{"service":"metakv","ports":[{"kind":"rpc","port":%d}]}]`, port), 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("AIRIM_SERVICES_FILE", registry)
	t.Setenv("AIRIM_BIND_HOST", "127.0.0.1")
	t.Setenv("AIRIM_METAKV_HOST", "127.0.0.1")
	ctx, stop := context.WithTimeout(context.Background(), 15*time.Second)
	done := make(chan error, 1)
	go func() { done <- serve(ctx, server) }()
	defer func() {
		stop()
		if err := <-done; err != nil {
			t.Error(err)
		}
	}()

	const path = "config/example/limits"
	client := kvclient.NewClient(addr)
	for {
		if _, err := client.Get(ctx, &pb.GetRequest{Key: path}); err == nil {
			break
		}
		if ctx.Err() != nil {
			t.Fatalf("metakv did not start: %v", ctx.Err())
		}
		time.Sleep(10 * time.Millisecond)
	}

	type settings struct {
		Limit int `json:"limit"`
	}
	gate := make(chan struct{})
	compacted := make(chan struct{}, 1)
	rejected := make(chan struct{}, 1)
	cfg, err := config.NewJsonConfig(ctx, "example", "limits", config.Options[settings]{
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
	version := put(`{"limit":10}`)
	waitSnapshot(version, true, 10)
	put(`{"limit":"invalid"}`)
	select {
	case <-rejected:
	case <-ctx.Done():
		t.Fatal("watch did not reject invalid typed JSON")
	}
	if cfg.Load().Version != version {
		t.Fatal("invalid JSON replaced the valid snapshot")
	}
	for range historyLimit {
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
}
