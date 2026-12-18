package main

import (
	"context"
	"fmt"
	"slices"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

func publishHashes(t *testing.T, s *Server, hashes ...uint64) {
	t.Helper()
	ctx := adminCtx(t)
	for i := 0; i < len(hashes); {
		req := new(pb.PublishBatchRequest)
		for len(req.Messages) < 100 && i < len(hashes) {
			id := fmt.Sprintf("e-%d", i)
			req.Messages = append(req.Messages, &pb.Message{Topic: "events", EventId: id, PartitionKey: id, Hash: hashes[i]})
			i++
		}
		res, err := s.PublishBatch(ctx, req)
		if err != nil || len(res.GetResults()) != len(req.Messages) {
			t.Fatalf("publish batch: %v %v", res, err)
		}
		for _, r := range res.Results {
			if r.Location == nil || r.Duplicate {
				t.Fatalf("append failed: %v", r)
			}
		}
	}
}

func runScheduler(t *testing.T, s *Server) {
	t.Helper()
	ctx, cancel := context.WithCancel(t.Context())
	done := s.start(ctx)
	t.Cleanup(func() { cancel(); <-done })
}

func TestOrderedFullHashIsolationAndRestart(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	store.catalog.Topics[0].Partitions = 4
	s := openTest(t, dir, store)
	const other = 1 << 63
	// All four messages land on physical partition zero. The two zero
	// hashes have different partition_keys and still share just one lane.
	publishHashes(t, s, 0, 0, other, other)
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	if s.logs["events"][0].next != 4 {
		t.Fatal("unexpected physical routing")
	}
	var unlocked atomic.Bool
	hold := make(chan struct{})
	release := sync.OnceFunc(func() { unlocked.Store(true); close(hold) })
	defer release()
	s.deliver = func(ctx context.Context, _, _ string, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		switch req.Offset {
		case 0:
			select {
			case <-hold:
			case <-ctx.Done():
				return nil, ctx.Err()
			}
		case 1:
			if !unlocked.Load() {
				t.Error("same hash overtook its head")
			}
		case 2, 3:
			if req.Message.Hash != other {
				t.Error("hash truncated on recovery")
			}
		default:
			t.Errorf("unexpected offset %d", req.Offset)
		}
		return &pb.DeliveryResponse{Status: &pb.Status{}}, nil
	}
	runScheduler(t, s)
	waitFor(t, func() bool { return stateIs(s, 3, pb.DeliveryState_COMPLETED) })
	if !stateIs(s, 0, pb.DeliveryState_INFLIGHT) || stateIs(s, 1, pb.DeliveryState_INFLIGHT) || stateIs(s, 1, pb.DeliveryState_COMPLETED) {
		t.Fatal("head must stay in flight and keep its follower waiting")
	}
	release()
	waitFor(t, func() bool { return stateIs(s, 1, pb.DeliveryState_COMPLETED) })
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.cursorCache[partitionKey("business", 0)] != 4 || len(s.states) != 0 || len(s.flows["business"][0].lanes) != 0 {
		t.Fatal("completed lane or exception leaked")
	}
}

func TestOrderedHashRetryBehindOtherBlockedHash(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	store.catalog.Subscriptions[0].BatchSize = 500
	s := openTest(t, dir, store)
	publishHashes(t, s, 1, 1, 2, 2)
	s.deliverBatch = func(_ context.Context, _, _ string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
		if len(req.Items) != 2 || req.Items[0].Offset != 0 || req.Items[1].Offset != 2 {
			t.Errorf("expected one head per hash: %v", req)
		}
		reply := ackBatch(req)
		for _, r := range reply.Results {
			r.Status = status(pb.ErrorCode_MQ_BUSY, "blocked")
		}
		return reply, nil
	}
	s.schedule(t.Context())
	s.workers.Wait()
	retry := func(offset uint64) {
		t.Helper()
		r, err := s.RetryDelivery(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", Offset: offset, ExpectedVersion: 1, OperationId: fmt.Sprint("retry-", offset), Reason: "test"})
		if err != nil || r.GetStatus().GetCode() != 0 {
			t.Fatalf("retry %d: %v %v", offset, r, err)
		}
	}
	var seen []uint64
	consume := func(_ context.Context, _, _ string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
		if len(req.Items) != 1 {
			t.Errorf("same hash in batch: %v", req)
		}
		for _, r := range req.Items {
			seen = append(seen, r.Offset)
		}
		return ackBatch(req), nil
	}
	s.deliverBatch = consume
	retry(2)
	for range 2 {
		s.schedule(t.Context())
		s.workers.Wait()
	}
	if !slices.Equal(seen, []uint64{2, 3}) || s.cursorCache[partitionKey("business", 0)] != 0 {
		t.Fatal("wrong order or cursor", seen)
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	s.deliverBatch = consume
	if !stateIs(s, 0, pb.DeliveryState_BLOCKED) || !stateIs(s, 3, pb.DeliveryState_COMPLETED) {
		t.Fatal("lost durable exceptions")
	}
	retry(0)
	for range 3 {
		s.schedule(t.Context())
		s.workers.Wait()
	}
	if !slices.Equal(seen, []uint64{2, 3, 0, 1}) || s.cursorCache[partitionKey("business", 0)] != 4 {
		t.Fatal("replayed completed hash", seen)
	}
}

func TestConcurrentHashGroupingAndOverlap(t *testing.T) {
	store := fixture(pb.DeliveryMode_CONCURRENT)
	store.catalog.Subscriptions[0].BatchSize = 2
	s := openTest(t, t.TempDir(), store)
	publishHashes(t, s, 7, 3, 7, 3, 7, 7, 7, 7)
	var mu sync.Mutex
	var batches [][]uint64
	block := make(chan struct{})
	release := sync.OnceFunc(func() { close(block) })
	defer release()
	s.deliverBatch = func(ctx context.Context, _, _ string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
		var offsets []uint64
		for _, item := range req.Items {
			offsets = append(offsets, item.Offset)
		}
		mu.Lock()
		batches = append(batches, offsets)
		mu.Unlock()
		if offsets[0] == 0 {
			select {
			case <-block:
			case <-ctx.Done():
				return nil, ctx.Err()
			}
		}
		return ackBatch(req), nil
	}
	runScheduler(t, s)
	waitFor(t, func() bool {
		return stateIs(s, 7, pb.DeliveryState_COMPLETED) && stateIs(s, 3, pb.DeliveryState_COMPLETED)
	})
	if !stateIs(s, 0, pb.DeliveryState_INFLIGHT) {
		t.Fatal("same-hash concurrent batches did not overlap")
	}
	release()
	waitFor(t, func() bool { return stateIs(s, 0, pb.DeliveryState_COMPLETED) })
	mu.Lock()
	defer mu.Unlock()
	slices.SortFunc(batches, func(a, b []uint64) int { return int(a[0]) - int(b[0]) })
	if fmt.Sprint(batches) != "[[0 2] [1 3] [4 5] [6 7]]" {
		t.Fatal("hashes not grouped", batches)
	}
}

func TestBufferedAckBarrierAndCleanup(t *testing.T) {
	store := fixture(pb.DeliveryMode_CONCURRENT)
	topic, sub := store.catalog.Topics[0], store.catalog.Subscriptions[0]
	topic.SyncMode, topic.RetentionSeconds = pb.SyncMode_ASYNC, proto.Uint32(0)
	sub.BatchSize, sub.RetryUnknown = 500, true
	dir := t.TempDir()
	s := openTest(t, dir, store)
	publishHashes(t, s, 1, 2, 3)
	s.deliverBatch = func(_ context.Context, _, _ string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
		return ackBatch(req), nil
	}
	s.schedule(t.Context())
	s.workers.Wait()
	part := s.logs["events"][0]
	if s.cursorCache[partitionKey("business", 0)] != 3 || part.queue.DurableOffset() != 0 {
		t.Fatal("async delivery waited for sync")
	}
	if off, _ := s.confirmed("events", 0); off != 0 {
		t.Fatal("cleanup crossed unflushed cursor", off)
	}
	s.maintain(time.Now())
	if part.base != 0 {
		t.Fatal("deleted uncommitted log")
	}
	if err := s.flushAsync(); err != nil {
		t.Fatal(err)
	}
	if off, _ := s.confirmed("events", 0); off != 3 || part.queue.DurableOffset() != 3 {
		t.Fatal("flush skipped payload or ack", off)
	}
	if len(s.engine.entries("delivery/")) != 0 {
		t.Fatal("acked prefix should need a cursor only")
	}
	s.maintain(time.Now())
	if part.base != 3 || len(part.records) != 0 {
		t.Fatal("committed prefix not trimmed")
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	if s.cursorCache[partitionKey("business", 0)] != 3 || s.logs["events"][0].base != 3 {
		t.Fatal("lost trimmed position")
	}
}

func TestEventWakeRetryAndTimedFlush(t *testing.T) {
	store := fixture(pb.DeliveryMode_ORDERED)
	store.catalog.Topics[0].SyncMode = pb.SyncMode_ASYNC
	sub := store.catalog.Subscriptions[0]
	sub.RetryUnknown = true
	s := openTest(t, t.TempDir(), store)
	var calls atomic.Int32
	s.deliver = func(_ context.Context, _, _ string, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		if calls.Add(1) == 1 {
			return &pb.DeliveryResponse{Status: status(pb.ErrorCode_MQ_BUSY, "retry"), Retryable: true}, nil
		}
		if req.Attempt != 2 {
			t.Errorf("attempt %d", req.Attempt)
		}
		return &pb.DeliveryResponse{Status: &pb.Status{}}, nil
	}
	runScheduler(t, s)
	publishTest(t, s, "a")
	waitFor(t, func() bool {
		cursor, err := s.engine.cursor(t.Context(), sub, 0)
		return err == nil && cursor == 1
	})
	if calls.Load() != 2 || s.logs["events"][0].queue.DurableOffset() != 1 {
		t.Fatal("idle retry or async flush did not run")
	}
}

func TestHashIsPartOfPublicationIdentity(t *testing.T) {
	store := fixture(pb.DeliveryMode_ORDERED)
	store.catalog.Topics[0].Partitions = 4
	s := openTest(t, t.TempDir(), store)
	msg := &pb.Message{Topic: "events", EventId: "same", Hash: 1<<63 | 3}
	conflict := proto.Clone(msg).(*pb.Message)
	conflict.Hash = 3
	req := &pb.PublishBatchRequest{Messages: []*pb.Message{msg, msg, conflict}}
	for i := range 2 {
		r, err := s.PublishBatch(adminCtx(t), req)
		if err != nil || len(r.Results) != 3 || r.Results[0].Duplicate != (i == 1) || !r.Results[1].Duplicate || r.Results[2].Status.GetCode() != int32(pb.ErrorCode_MQ_VERSION_CONFLICT) {
			t.Fatalf("dedup %v %v", r, err)
		}
		if r.Results[0].Location.GetPartition() != 3 || !proto.Equal(r.Results[0].Location, r.Results[1].Location) {
			t.Fatal("bad location", r)
		}
	}
	if s.logs["events"][3].queue.DurableOffset() != 1 {
		t.Fatal("default publication must be durable")
	}
	history, err := s.GetMessage(adminCtx(t), &pb.AdminRequest{Topic: "events", Partition: 3})
	if err != nil || len(history.Messages) != 1 || history.Messages[0].GetHash() != msg.Hash {
		t.Fatal("missing message hash", history, err)
	}
}

func TestOrderedAcrossPrefetchWindows(t *testing.T) {
	s := openTest(t, t.TempDir(), fixture(pb.DeliveryMode_ORDERED))
	hashes := make([]uint64, prefetchCount+1)
	hashes[prefetchCount] = 9
	publishHashes(t, s, hashes...)
	hold := make(chan struct{})
	defer close(hold)
	s.deliver = func(ctx context.Context, _, _ string, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		switch req.Offset {
		case 0:
			select {
			case <-hold:
			case <-ctx.Done():
				return nil, ctx.Err()
			}
			return &pb.DeliveryResponse{Status: status(pb.ErrorCode_MQ_BUSY, "block")}, nil
		case prefetchCount:
			return &pb.DeliveryResponse{Status: &pb.Status{}}, nil
		default:
			t.Errorf("overtook head: %d", req.Offset)
			return nil, fmt.Errorf("unexpected offset")
		}
	}
	runScheduler(t, s)
	waitFor(t, func() bool { return stateIs(s, prefetchCount, pb.DeliveryState_COMPLETED) })
	if !stateIs(s, 0, pb.DeliveryState_INFLIGHT) {
		t.Fatal("second hash waited for the first RPC")
	}
}

func TestExistingUnhashedRecordsAcrossPhysicalLogs(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	store.catalog.Topics[0].Partitions = 2
	s := openTest(t, dir, store)
	// Simulate a record written by the old partition_key router.
	body, err := proto.Marshal(&pb.Message{EventId: "old", Topic: "events", PartitionKey: "previous-key"})
	if err != nil {
		t.Fatal(err)
	}
	record, err := newQueueMessage(body)
	if err != nil {
		t.Fatal(err)
	}
	if _, err = s.logs["events"][1].queue.PutMessage(record); err != nil {
		t.Fatal(err)
	}
	publishTest(t, s, "new")
	if err = s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	var count atomic.Int32
	s.deliver = func(context.Context, string, string, *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		count.Add(1)
		return &pb.DeliveryResponse{Status: &pb.Status{}}, nil
	}
	for n := int32(1); n <= 2; n++ {
		s.schedule(t.Context())
		s.workers.Wait()
		if count.Load() != n {
			t.Fatal("unhashed records on different files did not share lane zero")
		}
	}
}

func TestAsyncPartialProgressAndStrictTransition(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_CONCURRENT)
	store.catalog.Topics[0].SyncMode = pb.SyncMode_ASYNC
	sub := store.catalog.Subscriptions[0]
	sub.BatchSize, sub.RetryUnknown = 500, true
	s := openTest(t, dir, store)
	publishHashes(t, s, 1, 2, 3)
	s.deliverBatch = func(_ context.Context, _, _ string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
		r := ackBatch(req)
		r.Results[1].Status = status(pb.ErrorCode_MQ_BUSY, "manual retry")
		return r, nil
	}
	s.schedule(t.Context())
	s.workers.Wait()
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	if s.cursorCache[partitionKey("business", 0)] != 1 || !stateIs(s, 1, pb.DeliveryState_BLOCKED) || !stateIs(s, 2, pb.DeliveryState_COMPLETED) {
		t.Fatal("graceful close lost buffered progress")
	}
	r, err := s.RetryDelivery(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", Offset: 1, ExpectedVersion: 1, OperationId: "retry", Reason: "test"})
	if err != nil || r.GetStatus().GetCode() != 0 {
		t.Fatal(r, err)
	}
	s.deliverBatch = func(_ context.Context, _, _ string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
		if len(req.Items) != 1 || req.Items[0].Offset != 1 || req.Items[0].Attempt != 2 {
			t.Errorf("replayed acknowledged messages: %v", req)
		}
		return ackBatch(req), nil
	}
	s.schedule(t.Context())
	s.workers.Wait()
	r, err = s.PauseDelivery(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", ExpectedVersion: 1, OperationId: "pause", Reason: "test"})
	if err != nil || r.GetStatus().GetCode() != 0 {
		t.Fatal(r, err)
	}
	updated := proto.Clone(s.subscription("business")).(*pb.Subscription)
	updated.RetryUnknown = false
	r, err = s.UpdateSubscription(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", SubscriptionConfig: updated, ExpectedVersion: 2, OperationId: "change", Reason: "test"})
	if err != nil || r.GetStatus().GetCode() != 0 {
		t.Fatal(r, err)
	}
	if n, err := s.engine.cursor(t.Context(), sub, 0); err != nil || n != 3 || len(s.dirty) != 0 {
		t.Fatalf("strict mode saw stale cursor: %d %v", n, err)
	}
}

func TestStrictSubscriberOnBufferedTopic(t *testing.T) {
	store := fixture(pb.DeliveryMode_ORDERED)
	store.catalog.Topics[0].SyncMode = pb.SyncMode_ASYNC
	s := openTest(t, t.TempDir(), store)
	publishTest(t, s, "first")
	s.deliver = func(context.Context, string, string, *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		if s.logs["events"][0].queue.DurableOffset() != 1 || len(s.engine.entries("delivery/")) != 1 {
			t.Error("payload or strict attempt missing before RPC")
		}
		return &pb.DeliveryResponse{Status: &pb.Status{}}, nil
	}
	s.schedule(t.Context())
	s.workers.Wait()
	if n, err := s.engine.cursor(t.Context(), store.catalog.Subscriptions[0], 0); err != nil || n != 1 || len(s.dirty) != 0 {
		t.Fatal("strict outcome was delayed", n, err)
	}
}

func TestSimultaneousStrictAcksSharePhysicalCursor(t *testing.T) {
	const n = 64
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	s := openTest(t, dir, store)
	hashes := make([]uint64, n)
	for i := range hashes {
		hashes[i] = uint64(i)
	}
	publishHashes(t, s, hashes...)
	gate := make(chan struct{})
	release := sync.OnceFunc(func() { close(gate) })
	defer release()
	var started atomic.Int32
	s.deliver = func(ctx context.Context, _, _ string, r *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		if r.Offset != r.Message.Hash {
			t.Error("callback did not match log")
		}
		started.Add(1)
		select {
		case <-gate:
		case <-ctx.Done():
			return nil, ctx.Err()
		}
		return &pb.DeliveryResponse{Status: &pb.Status{}}, nil
	}
	s.schedule(t.Context())
	waitFor(t, func() bool { return started.Load() == n })
	release()
	s.workers.Wait()
	if s.fatal != nil || len(s.states) != 0 || len(s.engine.entries("delivery/")) != 0 {
		t.Fatal("leftover in-flight head", s.fatal)
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	if s.cursorCache[partitionKey("business", 0)] != n {
		t.Fatal("grouped journal replay lost an acknowledgement")
	}
}
