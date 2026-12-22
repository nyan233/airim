package main

import (
	"context"
	"errors"
	"fmt"
	"slices"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

func TestSubscriptionTimeoutBounds(t *testing.T) {
	store := fixture(pb.DeliveryMode_ORDERED)
	sub := store.catalog.Subscriptions[0]
	for _, tc := range []struct {
		ms    uint32
		valid bool
	}{{0, false}, {1, true}, {3_600_000, true}, {3_600_001, false}} {
		sub.TimeoutMs = tc.ms
		if err := validateSubscription(sub, store.catalog.Topics[0]); (err == nil) != tc.valid {
			t.Errorf("timeout_ms=%d: want valid=%t, got err=%v", tc.ms, tc.valid, err)
		}
	}
}

func TestBatchOutboxHeadersAndOrderedCallbackBudget(t *testing.T) {
	store := fixture(pb.DeliveryMode_ORDERED)
	store.catalog.Subscriptions[0].TimeoutMs = 3_600_000
	s := openTest(t, t.TempDir(), store)
	req := &pb.PublishBatchRequest{Messages: []*pb.Message{
		{Topic: "events", EventId: "a", Headers: []*pb.HeaderKeyValue{{Key: "req_id", Value: "request-a"}, {Key: "airim-deadline", Value: "1"}}},
		{Topic: "events", EventId: "bad", Headers: []*pb.HeaderKeyValue{{Key: "req_id"}, {Key: "req_id"}}},
		{Topic: "events", EventId: "b", Headers: []*pb.HeaderKeyValue{{Key: "req_id", Value: "request-b"}}},
		{Topic: "events", EventId: "c"},
	}}
	res, err := s.PublishBatch(adminCtx(t), req)
	if err != nil || len(res.GetResults()) != 4 || res.Results[1].GetStatus().GetCode() != int32(pb.ErrorCode_MQ_INVALID_ARGUMENT) {
		t.Fatalf("bad per-item response: %v %v", res, err)
	}
	earliest := time.Now().Add(time.Hour)
	s.deliver = func(ctx context.Context, _, _ string, r *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		if deadline, ok := ctx.Deadline(); !ok || deadline.Before(earliest) || deadline.After(time.Now().Add(time.Hour)) {
			t.Errorf("expected a one-hour callback deadline, got %v", deadline)
		}
		want := map[string]string{"a": "request-a", "b": "request-b", "c": "original-request"}
		if id := r.Message.EventId; want[id] == "" || rpc.HeadersFromContext(ctx).ReqID != want[id] {
			t.Errorf("wrong context on %s", id)
		}
		for _, h := range r.Message.Headers {
			if h.Key == "airim-deadline" {
				t.Error("persisted expired deadline")
			}
		}
		return &pb.DeliveryResponse{Status: &pb.Status{}}, nil
	}
	runScheduler(t, s)
	waitFor(t, func() bool { return stateIs(s, 2, pb.DeliveryState_COMPLETED) })
}

func ackBatch(req *pb.DeliveryBatchRequest) *pb.DeliveryBatchResponse {
	reply := &pb.DeliveryBatchResponse{Status: &pb.Status{Source: "consumer"}}
	for range req.Items {
		reply.Results = append(reply.Results, &pb.DeliveryResponse{Status: &pb.Status{Source: "consumer"}})
	}
	return reply
}

func TestBatch500PartialRetryRestart(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_CONCURRENT)
	sub := store.catalog.Subscriptions[0]
	store.catalog.Topics[0].MaxInflightPerPartition = 1
	sub.BatchSize = 501
	if validateSubscription(sub, store.catalog.Topics[0]) == nil {
		t.Fatal("batch size exceeds limit")
	}
	sub.BatchSize = 500
	s := openTest(t, dir, store)
	for i := range 501 {
		publishTest(t, s, fmt.Sprint(i))
	}
	s.deliverBatch = func(_ context.Context, _, _ string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
		if len(req.Items) != 500 {
			t.Errorf("got %d items", len(req.Items))
			return nil, errors.New("bad size")
		}
		for i, r := range req.Items {
			if r.Offset != uint64(i) || r.Partition != 0 || r.Message.EventId != fmt.Sprint(i) || r.Attempt != 1 {
				t.Errorf("bad item %v", r)
				break
			}
		}
		reply := ackBatch(req)
		reply.Results[47] = &pb.DeliveryResponse{Status: status(pb.ErrorCode_MQ_BUSY, "retry"), Retryable: true}
		return reply, nil
	}
	s.schedule(t.Context())
	s.workers.Wait()
	if s.cursorCache[partitionKey(sub.Id, 0)] != 47 || !stateIs(s, 47, pb.DeliveryState_RETRY) || !stateIs(s, 499, pb.DeliveryState_COMPLETED) {
		t.Fatal("bad partial acknowledgement", s.fatal)
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	var seen []uint64
	s.deliverBatch = func(_ context.Context, _, _ string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
		for _, r := range req.Items {
			seen = append(seen, r.Offset)
		}
		return ackBatch(req), nil
	}
	tickUntil(t, s, func() bool {
		return stateIs(s, 47, pb.DeliveryState_COMPLETED) && stateIs(s, 500, pb.DeliveryState_COMPLETED)
	})
	s.workers.Wait()
	slices.Sort(seen) // the retry may become due after offset 500 is dispatched
	if fmt.Sprint(seen) != "[47 500]" || s.cursorCache[partitionKey(sub.Id, 0)] != 501 {
		t.Fatal("successful entries replayed or cursor skipped", seen)
	}
}

func TestBatchUnknownOutcomeAndInFlightRecovery(t *testing.T) {
	for _, retry := range []bool{true, false} {
		dir := t.TempDir()
		store := fixture(pb.DeliveryMode_CONCURRENT)
		sub := store.catalog.Subscriptions[0]
		sub.BatchSize, sub.RetryUnknown = 500, retry
		s := openTest(t, dir, store)
		publishTest(t, s, "one")
		publishTest(t, s, "two")
		s.deliverBatch = func(_ context.Context, _, _ string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
			return &pb.DeliveryBatchResponse{Status: &pb.Status{Source: "consumer"}, Results: ackBatch(req).Results[:1]}, nil
		}
		s.schedule(t.Context())
		s.workers.Wait()
		want := pb.DeliveryState_BLOCKED
		if retry {
			want = pb.DeliveryState_RETRY
		}
		if !stateIs(s, 0, want) || !stateIs(s, 1, want) {
			t.Fatalf("short reply should be %v", want)
		}
		for _, d := range s.states {
			d.State = pb.DeliveryState_INFLIGHT
			if err := s.save(t.Context(), deliveryKey(sub.Id, 0, d.Location.Offset), d); err != nil {
				t.Fatal(err)
			}
		}
		if err := s.Close(); err != nil {
			t.Fatal(err)
		}
		s = openTest(t, dir, store)
		if !stateIs(s, 0, want) || !stateIs(s, 1, want) || s.cursorCache[partitionKey(sub.Id, 0)] != 0 {
			t.Fatal("lost interrupted batch")
		}
	}
}
