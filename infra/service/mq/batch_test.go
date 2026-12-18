package main

import (
	"context"
	"errors"
	"fmt"
	"slices"
	"testing"

	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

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
