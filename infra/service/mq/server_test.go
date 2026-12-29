package main

import (
	"context"
	"errors"
	"fmt"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

type memoryCatalog struct {
	mu      sync.Mutex
	catalog *pb.Catalog
	version uint64
	owner   string
}

func (m *memoryCatalog) Load(context.Context) (*pb.Catalog, uint64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	return proto.Clone(m.catalog).(*pb.Catalog), m.version, nil
}
func (m *memoryCatalog) Save(_ context.Context, c *pb.Catalog, expected uint64) (uint64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if expected != m.version {
		return m.version, errCAS
	}
	m.catalog = proto.Clone(c).(*pb.Catalog)
	m.version++
	return m.version, nil
}
func (m *memoryCatalog) Claim(_ context.Context, id string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if m.owner != "" && m.owner != id {
		return errors.New("owner conflict")
	}
	m.owner = id
	return nil
}
func fixture(mode pb.DeliveryMode) *memoryCatalog {
	concurrency := uint32(1)
	if mode == pb.DeliveryMode_CONCURRENT {
		concurrency = 2
	}
	return &memoryCatalog{catalog: &pb.Catalog{Topics: []*pb.Topic{{Name: "events", Partitions: 1, Mode: mode, MaxInflightPerPartition: concurrency, MaxBytes: 16 << 20, Version: 1}}, Subscriptions: []*pb.Subscription{{Id: "business", Topic: "events", TargetService: "consumer", TargetMethod: "Handle", TimeoutMs: 1000, RetryIntervalMs: 10, Version: 1}}}, version: 1}
}
func openTest(t *testing.T, dir string, store *memoryCatalog) *Server {
	t.Helper()
	s, err := openServer(context.Background(), dir, "mq-test", store)
	if err != nil {
		t.Fatal(err)
	}
	s.ready = true
	t.Cleanup(func() {
		if err := s.Close(); err != nil {
			t.Errorf("close MQ: %v", err)
		}
	})
	return s
}

func TestChannelCursorOwnsProgressAcrossRestart(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	s := openTest(t, dir, store)
	publishTest(t, s, "A")
	publishTest(t, s, "B")
	s.deliver = func(context.Context, string, string, *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		return &pb.DeliveryResponse{Status: status(rpcerror.Success, "")}, nil
	}
	tickUntil(t, s, func() bool { return stateIs(s, 1, pb.DeliveryState_COMPLETED) })
	offset, err := s.engine.cursor(context.Background(), s.subscription("business"), 0)
	if err != nil || offset != 2 {
		t.Fatalf("channel cursor: %d %v", offset, err)
	}
	if len(s.engine.entries("cursor/")) != 1 {
		t.Fatal("channel progress was not persisted")
	}
	if err = s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	offset, err = s.engine.cursor(context.Background(), s.subscription("business"), 0)
	if err != nil || offset != 2 || s.cursorCache[partitionKey("business", 0)] != 2 {
		t.Fatalf("channel progress did not recover: %d %v", offset, err)
	}
}

func TestRecoveryReconstructsChannelCursorFromCompletions(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_CONCURRENT)
	s := openTest(t, dir, store)
	publishTest(t, s, "A")
	publishTest(t, s, "B")
	// Seed completion records to verify conservative cursor reconstruction.
	for offset, id := range []string{"A", "B"} {
		d := &pb.Delivery{Location: &pb.Location{Topic: "events", Partition: 0, Offset: uint64(offset)}, SubscriptionId: "business", EventId: id, State: pb.DeliveryState_COMPLETED}
		if err := s.save(context.Background(), deliveryKey("business", 0, uint64(offset)), d); err != nil {
			t.Fatal(err)
		}
	}
	offset, err := s.engine.cursor(context.Background(), s.subscription("business"), 0)
	if err != nil || offset != 0 {
		t.Fatalf("cursor unexpectedly advanced: %d %v", offset, err)
	}
	if err = s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	offset, err = s.engine.cursor(context.Background(), s.subscription("business"), 0)
	if err != nil || offset != 2 {
		t.Fatalf("completion/cursor gap was not repaired: %d %v", offset, err)
	}
}

func TestPauseOperationIsMonotonicAndStatsIncludeSubscription(t *testing.T) {
	s := openTest(t, t.TempDir(), fixture(pb.DeliveryMode_ORDERED))
	publishTest(t, s, "A")
	release := make(chan struct{})
	s.deliver = func(ctx context.Context, _, _ string, _ *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		select {
		case <-release:
			return &pb.DeliveryResponse{Status: status(rpcerror.Success, "")}, nil
		case <-ctx.Done():
			return nil, ctx.Err()
		}
	}
	s.schedule(context.Background())
	paused, err := s.PauseDelivery(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", ExpectedVersion: 1, OperationId: "pause-active", Reason: "maintenance"})
	if err != nil || paused.Operations[0].State != "PAUSING" {
		t.Fatalf("pause didn't reflect in-flight work: %v %v", paused, err)
	}
	close(release)
	waitFor(t, func() bool { return stateIs(s, 0, pb.DeliveryState_COMPLETED) })
	if _, err = s.ResumeDelivery(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", ExpectedVersion: 2, OperationId: "resume-active", Reason: "resume"}); err != nil {
		t.Fatal(err)
	}
	stats, err := s.GetTopicStats(adminCtx(t), &pb.AdminRequest{Topic: "events"})
	if err != nil || len(stats.Partitions) != 1 || stats.Partitions[0].SubscriptionId != "business" || stats.Partitions[0].Pending != 0 {
		t.Fatalf("bad topic stats: %v %v", stats, err)
	}
	operation, err := s.GetOperation(adminCtx(t), &pb.AdminRequest{OperationId: "pause-active"})
	if err != nil || operation.Operations[0].State != "SUCCEEDED" {
		t.Fatalf("pause operation didn't finish: %v %v", operation, err)
	}
}

func TestResumeSelectedPartitionFromGlobalPause(t *testing.T) {
	store := fixture(pb.DeliveryMode_ORDERED)
	store.catalog.Topics[0].Partitions = 2
	s := openTest(t, t.TempDir(), store)
	if reply, _ := s.PauseDelivery(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", ExpectedVersion: 1, OperationId: "pause-all", Reason: "maintenance"}); reply.Status.GetCode() != rpcerror.Success {
		t.Fatal(reply)
	}
	if reply, _ := s.ResumeDelivery(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", ExpectedVersion: 2, Partitions: []uint32{1}, OperationId: "resume-part", Reason: "partial resume"}); reply.Status.GetCode() != rpcerror.Success {
		t.Fatal(reply)
	}
	sub := s.subscription("business")
	if !paused(sub, 0) || paused(sub, 1) {
		t.Fatal("partial resume did not preserve the other partition's pause")
	}
}
func adminCtx(t *testing.T) context.Context {
	t.Helper()
	ctx, err := rpc.RestoreHeaders(context.Background(), []rpc.HeaderValue{{Key: "req_id", Value: "original-request"}, {Key: "call_id", Value: "201"}, {Key: "call_from_id", Value: "101"}, {Key: "from_service", Value: "publisher"}, {Key: "future-header", Value: "preserved"}})
	if err != nil {
		t.Fatal(err)
	}
	return ctx
}
func publishTest(t *testing.T, s *Server, id string) *pb.PublishResponse {
	t.Helper()
	result, err := s.Publish(adminCtx(t), &pb.PublishRequest{Message: &pb.Message{EventId: id, Topic: "events", Payload: []byte(id)}})
	if err != nil || result.Status.GetCode() != rpcerror.Success {
		t.Fatalf("publish: %v %v", result, err)
	}
	return result
}
func waitFor(t *testing.T, fn func() bool) {
	t.Helper()
	deadline := time.Now().Add(5 * time.Second)
	for time.Now().Before(deadline) {
		if fn() {
			return
		}
		time.Sleep(time.Millisecond)
	}
	t.Fatal("condition did not become true")
}
func stateIs(s *Server, offset uint64, state pb.DeliveryState) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	if offset < s.cursorCache[partitionKey("business", 0)] {
		return state == pb.DeliveryState_COMPLETED
	}
	d := s.states[deliveryKey("business", 0, offset)]
	return d != nil && d.State == state
}
func tickUntil(t *testing.T, s *Server, fn func() bool) {
	t.Helper()
	waitFor(t, func() bool { s.schedule(context.Background()); return fn() })
}

func TestPublishReopenIdempotencyAndHeaderSnapshot(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	s := openTest(t, dir, store)
	location := publishTest(t, s, "A").Location
	msg, err := s.read(context.Background(), "events", 0, 0)
	if err != nil {
		t.Fatal(err)
	}
	restored, err := restore(context.Background(), msg.Headers)
	if err != nil {
		t.Fatal(err)
	}
	if h := rpc.HeadersFromContext(restored); h.ReqID != "original-request" || h.CallID != 201 || h.CallFromID != 101 {
		t.Fatalf("lost trace: %+v", h)
	}
	found := false
	for _, h := range msg.Headers {
		if h.Key == "future-header" && h.Value == "preserved" {
			found = true
		}
	}
	if !found {
		t.Fatal("lost future header")
	}
	if err = s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	defer s.Close()
	result := publishTest(t, s, "A")
	if !result.Duplicate || !proto.Equal(result.Location, location) {
		t.Fatalf("not deduplicated: %v", result)
	}
	bad, _ := s.Publish(adminCtx(t), &pb.PublishRequest{Message: &pb.Message{EventId: "A", Topic: "events", Payload: []byte("different")}})
	if bad.Status.GetCode() != int32(pb.ErrorCode_MQ_VERSION_CONFLICT) || !bad.Duplicate || !proto.Equal(bad.Location, location) {
		t.Fatal("conflicting event must retain its original committed location and return an error")
	}
	if s.logs["events"][0].next != 1 {
		t.Fatal("duplicate append")
	}
}
func TestOrderedFailureHoldsFollowingMessage(t *testing.T) {
	s := openTest(t, t.TempDir(), fixture(pb.DeliveryMode_ORDERED))
	defer s.Close()
	publishTest(t, s, "A")
	publishTest(t, s, "B")
	var allowA atomic.Bool
	var sawB atomic.Bool
	s.deliver = func(_ context.Context, _, _ string, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		if req.Message.EventId == "B" {
			sawB.Store(true)
		}
		if req.Message.EventId == "A" && !allowA.Load() {
			return &pb.DeliveryResponse{Status: status(pb.ErrorCode_MQ_BUSY, "try later"), Retryable: true}, nil
		}
		return &pb.DeliveryResponse{Status: status(rpcerror.Success, "")}, nil
	}
	tickUntil(t, s, func() bool { return stateIs(s, 0, pb.DeliveryState_RETRY) })
	for range 10 {
		s.schedule(context.Background())
		time.Sleep(time.Millisecond)
	}
	if sawB.Load() {
		t.Fatal("B ran before A succeeded")
	}
	allowA.Store(true)
	tickUntil(t, s, func() bool { return stateIs(s, 1, pb.DeliveryState_COMPLETED) })
	if !stateIs(s, 0, pb.DeliveryState_COMPLETED) || s.cursorCache[partitionKey("business", 0)] != 2 {
		t.Fatal("progress did not advance contiguously")
	}
}
func TestConcurrentCompletionSurvivesRestartWithoutSkippingFailure(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_CONCURRENT)
	s := openTest(t, dir, store)
	publishTest(t, s, "A")
	publishTest(t, s, "B")
	startedA := make(chan struct{})
	releaseA := make(chan struct{})
	var bCount atomic.Int32
	s.deliver = func(_ context.Context, _, _ string, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		if req.Message.EventId == "A" {
			close(startedA)
			<-releaseA
			return &pb.DeliveryResponse{Status: status(pb.ErrorCode_MQ_BUSY, "manual repair"), Retryable: false}, nil
		}
		bCount.Add(1)
		return &pb.DeliveryResponse{Status: status(rpcerror.Success, "")}, nil
	}
	s.schedule(context.Background())
	<-startedA
	waitFor(t, func() bool { return stateIs(s, 1, pb.DeliveryState_COMPLETED) })
	s.mu.Lock()
	progress := s.cursorCache[partitionKey("business", 0)]
	s.mu.Unlock()
	if progress != 0 {
		t.Fatal("B skipped unfinished A")
	}
	close(releaseA)
	waitFor(t, func() bool { return stateIs(s, 0, pb.DeliveryState_BLOCKED) })
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	defer s.Close()
	if !stateIs(s, 1, pb.DeliveryState_COMPLETED) || !stateIs(s, 0, pb.DeliveryState_BLOCKED) {
		t.Fatal("lost independent completion states")
	}
	s.deliver = func(_ context.Context, _, _ string, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		if req.Message.EventId == "B" {
			bCount.Add(1)
		}
		return &pb.DeliveryResponse{Status: status(rpcerror.Success, "")}, nil
	}
	retry, err := s.RetryDelivery(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", Offset: 0, ExpectedVersion: 1, OperationId: "repair-A", Reason: "consumer verified"})
	if err != nil || retry.Status.GetCode() != rpcerror.Success {
		t.Fatalf("retry: %v %v", retry, err)
	}
	tickUntil(t, s, func() bool { return stateIs(s, 0, pb.DeliveryState_COMPLETED) })
	if bCount.Load() != 1 {
		t.Fatal("already completed B was redelivered")
	}
	if s.cursorCache[partitionKey("business", 0)] != 2 {
		t.Fatal("gap did not close")
	}
}
func TestUnknownRPCResultBlocksOrderedPartitionAndRecovery(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	s := openTest(t, dir, store)
	publishTest(t, s, "A")
	publishTest(t, s, "B")
	var calls atomic.Int32
	s.deliver = func(context.Context, string, string, *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		calls.Add(1)
		return nil, context.DeadlineExceeded
	}
	tickUntil(t, s, func() bool { return stateIs(s, 0, pb.DeliveryState_BLOCKED) })
	for range 5 {
		s.schedule(context.Background())
	}
	if calls.Load() != 1 {
		t.Fatal("overlapped uncertain attempt")
	}
	// Wait for the attempt (including its completion log) before mutating
	// the otherwise immutable delivery to simulate a crash during the RPC.
	s.workers.Wait()
	d := s.states[deliveryKey("business", 0, 0)]
	d.State = pb.DeliveryState_INFLIGHT
	if err := s.save(context.Background(), deliveryKey("business", 0, 0), d); err != nil {
		t.Fatal(err)
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	defer s.Close()
	if !stateIs(s, 0, pb.DeliveryState_BLOCKED) {
		t.Fatal("unknown in-flight attempt was silently retried")
	}
}
func TestAdminVersionIdempotencyPauseWithoutCredentials(t *testing.T) {
	s := openTest(t, t.TempDir(), fixture(pb.DeliveryMode_ORDERED))
	defer s.Close()
	ctx := adminCtx(t)
	listed, err := s.ListTopics(context.Background(), &pb.AdminRequest{})
	if err != nil || listed.Status.GetCode() != rpcerror.Success || len(listed.Topics) != 1 {
		t.Fatalf("internal query requires no credential: %v %v", listed, err)
	}
	pause := &pb.AdminRequest{Topic: "events", ExpectedVersion: 1, OperationId: "pause", Reason: "maintenance"}
	reply, err := s.PausePublish(ctx, pause)
	if err != nil || reply.Status.GetCode() != rpcerror.Success {
		t.Fatalf("pause: %v %v", reply, err)
	}
	again, _ := s.PausePublish(ctx, pause)
	if again.Status.GetCode() != rpcerror.Success || len(again.Operations) != 1 {
		t.Fatal("idempotent operation failed")
	}
	bad := proto.Clone(pause).(*pb.AdminRequest)
	bad.Reason = "changed"
	conflict, _ := s.PausePublish(ctx, bad)
	if conflict.Status.GetCode() != int32(pb.ErrorCode_MQ_VERSION_CONFLICT) {
		t.Fatal("operation_id content changed")
	}
	result, _ := s.Publish(ctx, &pb.PublishRequest{Message: &pb.Message{EventId: "A", Topic: "events"}})
	if result.Status.GetCode() != int32(pb.ErrorCode_MQ_PAUSED) {
		t.Fatal("pause publication ignored")
	}
	stale, _ := s.ResumePublish(ctx, &pb.AdminRequest{Topic: "events", ExpectedVersion: 1, OperationId: "resume", Reason: "maintenance complete"})
	if stale.Status.GetCode() != int32(pb.ErrorCode_MQ_VERSION_CONFLICT) {
		t.Fatal("stale version accepted")
	}
	update := proto.Clone(s.topic("events")).(*pb.Topic)
	update.Mode = pb.DeliveryMode_CONCURRENT
	update.MaxInflightPerPartition = 2
	mode, _ := s.UpdateTopic(ctx, &pb.AdminRequest{Topic: "events", TopicConfig: update, ExpectedVersion: 2, OperationId: "mode", Reason: "change"})
	if mode.Status.GetCode() != int32(pb.ErrorCode_MQ_ORDER_CONFLICT) {
		t.Fatal("mode changed with no migration")
	}
}
func TestDataDirectoryAndDeploymentOwnership(t *testing.T) {
	store := fixture(pb.DeliveryMode_ORDERED)
	dir := t.TempDir()
	s := openTest(t, dir, store)
	defer s.Close()
	if other, err := openServer(context.Background(), dir, "other", store); err == nil {
		other.Close()
		t.Fatal("same directory opened twice")
	}
	if other, err := openServer(context.Background(), t.TempDir(), "other", store); err == nil {
		other.Close()
		t.Fatal("independent logs joined same deployment")
	}
}
func TestReplayRetainsIdentityAndOriginalProgress(t *testing.T) {
	s := openTest(t, t.TempDir(), fixture(pb.DeliveryMode_ORDERED))
	defer s.Close()
	publishTest(t, s, "A")
	s.deliver = func(context.Context, string, string, *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		return &pb.DeliveryResponse{Status: status(rpcerror.Success, "")}, nil
	}
	tickUntil(t, s, func() bool { return stateIs(s, 0, pb.DeliveryState_COMPLETED) })
	out, err := s.CreateReplay(adminCtx(t), &pb.AdminRequest{SubscriptionId: "business", ExpectedVersion: 1, ReplaySubscriptionId: "rebuild", ReplayRanges: []*pb.ReplayRange{{Partition: 0, StartOffset: 0, EndOffset: 0}}, OperationId: "replay", Reason: "rebuild view"})
	if err != nil || out.Status.GetCode() != rpcerror.Success {
		t.Fatalf("replay: %v %v", out, err)
	}
	var replayed atomic.Bool
	s.deliver = func(ctx context.Context, _, _ string, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		if req.SubscriptionId != "rebuild" || req.Message.EventId != "A" || rpc.HeadersFromContext(ctx).ReqID != "original-request" {
			return nil, fmt.Errorf("replay identity changed")
		}
		replayed.Store(true)
		return &pb.DeliveryResponse{Status: status(rpcerror.Success, "")}, nil
	}
	tickUntil(t, s, func() bool { s.mu.Lock(); defer s.mu.Unlock(); return s.cursorCache[partitionKey("rebuild", 0)] == 1 })
	if !replayed.Load() || s.cursorCache[partitionKey("business", 0)] != 1 {
		t.Fatal("replay altered original progress")
	}
}
