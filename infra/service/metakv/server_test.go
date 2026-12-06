package main

import (
	"context"
	"sync"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/service/metakv/client/pb"
)

func TestVersionsSurviveConcurrentWriteDeleteAndReopen(t *testing.T) {
	ctx := context.Background()
	dir := t.TempDir()
	s, err := openServer(dir)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		if s != nil {
			_ = s.db.Close()
		}
	})

	snapshot, err := s.Get(ctx, &pb.GetRequest{Key: "key"})
	if err != nil || snapshot.Exists || snapshot.Version != 0 {
		t.Fatalf("unset key: %v, %v", snapshot, err)
	}
	version := uint64(1)
	var writers sync.WaitGroup
	results := make(chan *pb.WriteResponse, 2)
	for _, value := range []string{"a", "b"} {
		writers.Add(1)
		go func() {
			defer writers.Done()
			result, err := s.Put(ctx, &pb.PutRequest{Key: "key", Version: &version, Value: []byte(value)})
			if err != nil {
				t.Error(err)
				return
			}
			results <- result
		}()
	}
	writers.Wait()
	close(results)
	conflicts := 0
	for result := range results {
		if result.Version != 1 {
			t.Fatalf("write response: %v", result)
		}
		if result.Conflict {
			conflicts++
		}
	}
	if conflicts != 1 {
		t.Fatalf("expected one conflict, got %d", conflicts)
	}
	if result, err := s.Delete(ctx, &pb.DeleteRequest{Key: "key"}); err != nil || result.Version != 2 {
		t.Fatalf("delete: %v, %v", result, err)
	}
	snapshot, err = s.Get(ctx, &pb.GetRequest{Key: "key"})
	if err != nil || snapshot.Exists || snapshot.Version != 2 {
		t.Fatalf("deleted key: %v, %v", snapshot, err)
	}
	if err := s.db.Close(); err != nil {
		t.Fatal(err)
	}
	s, err = openServer(dir)
	if err != nil {
		t.Fatal(err)
	}
	result, err := s.Put(ctx, &pb.PutRequest{Key: "key", Value: []byte("new")})
	if err != nil || result.Version != 3 {
		t.Fatalf("recreate: %v, %v", result, err)
	}
	watch, err := s.Watch(ctx, &pb.WatchRequest{Key: "key"})
	if err != nil || len(watch.Events) != 3 || watch.Events[0].Version != 1 ||
		!watch.Events[1].Deleted || watch.Events[1].Version != 2 ||
		watch.Events[2].Version != 3 || string(watch.Events[2].Value) != "new" {
		t.Fatalf("persisted history: %v, %v", watch, err)
	}
}

func TestWatchWakesAfterCommitAndDetectsCompaction(t *testing.T) {
	s, err := openServer(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = s.db.Close() })
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	wake := make(chan *pb.WatchResponse, 1)
	go func() {
		result, err := s.Watch(ctx, &pb.WatchRequest{Key: "key", MaxWaitMs: 4000})
		if err != nil {
			t.Error(err)
		}
		wake <- result
	}()
	for len(s.watchSlots) == 0 && ctx.Err() == nil {
		time.Sleep(time.Millisecond)
	}
	if _, err := s.Put(ctx, &pb.PutRequest{Key: "key", Value: []byte("first")}); err != nil {
		t.Fatal(err)
	}
	select {
	case result := <-wake:
		if len(result.GetEvents()) != 1 || string(result.Events[0].Value) != "first" {
			t.Fatalf("watch result: %v", result)
		}
	case <-ctx.Done():
		t.Fatal("watch did not wake on commit")
	}

	for range historyLimit {
		if _, err := s.Put(ctx, &pb.PutRequest{Key: "key"}); err != nil {
			t.Fatal(err)
		}
	}
	compacted, err := s.Watch(ctx, &pb.WatchRequest{Key: "key"})
	if err != nil || compacted.CompactedBefore != 2 || len(compacted.Events) != 0 {
		t.Fatalf("compaction result: %v, %v", compacted, err)
	}
	batch, err := s.Watch(ctx, &pb.WatchRequest{Key: "key", AfterVersion: 1})
	if err != nil || len(batch.Events) != batchLimit || batch.Events[0].Version != 2 ||
		batch.Events[batchLimit-1].Version != batchLimit+1 {
		t.Fatalf("retained batch: %v, %v", batch, err)
	}
}
