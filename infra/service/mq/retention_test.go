package main

import (
	"bytes"
	"context"
	"encoding/base64"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

func ackEvent(context.Context, string, string, *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
	return &pb.DeliveryResponse{Status: &pb.Status{Source: "consumer"}}, nil
}

func TestRetainedHistoryAndRestart(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	s := openTest(t, dir, store)
	s.deliver = ackEvent
	publishTest(t, s, "a")
	tickUntil(t, s, func() bool { return stateIs(s, 0, pb.DeliveryState_COMPLETED) })
	s.workers.Wait()
	if len(s.states) != 0 || len(s.engine.entries("delivery/")) != 0 {
		t.Fatal("completed prefix retained in memory")
	}
	now := time.Now().Add(time.Minute)
	s.maintain(now)
	if err := s.engine.checkpoint(now); err != nil {
		t.Fatal(err)
	}
	if s.engine.runtime.BaseOffset() != s.engine.runtime.NextOffset() {
		t.Fatal("journal was not released")
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	s.maintain(now.Add(time.Hour - time.Second))
	req := &pb.AdminRequest{Topic: "events", SubscriptionId: "business"}
	for _, action := range []string{"GetMessage", "ListMessages", "GetDelivery", "ListDeliveries"} {
		r, err := s.admin(adminCtx(t), req, action)
		if err != nil || r.Status.GetCode() != 0 || len(r.Deliveries)+len(r.Messages) != 1 {
			t.Fatal(action, r, err)
		}
		if len(r.Deliveries) > 0 && r.Deliveries[0].State != pb.DeliveryState_COMPLETED {
			t.Fatal(r)
		}
	}
	if !publishTest(t, s, "a").Duplicate {
		t.Fatal("dedup expired early")
	}
	s.maintain(now.Add(time.Hour))
	if s.fatal != nil || s.bytes["events"] != 0 || len(s.indexes["events"]) != 0 || s.logs["events"][0].base != 1 {
		t.Fatal(s.fatal, s.logs, s.bytes)
	}
	for _, action := range []string{"GetMessage", "GetDelivery", "ListMessages", "ListDeliveries", "CreateReplay"} {
		q := proto.Clone(req).(*pb.AdminRequest)
		if strings.HasPrefix(action, "List") {
			q.PageToken = "0"
		}
		if action == "CreateReplay" {
			q.ReplaySubscriptionId = "replay"
			q.ReplayRanges = []*pb.ReplayRange{{}}
			q.ExpectedVersion = 1
			q.OperationId = "expired"
			q.Reason = "test"
		}
		r, err := s.admin(adminCtx(t), q, action)
		if err != nil || r.Status.GetCode() != int32(pb.ErrorCode_MQ_HISTORY_LOST) {
			t.Fatal(action, r, err)
		}
	}
	if r := publishTest(t, s, "a"); r.Duplicate || r.Location.Offset != 1 {
		t.Fatal(r)
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	if r, err := s.admin(adminCtx(t), req, "ListMessages"); err != nil || len(r.Messages) != 1 || r.Messages[0].EventId != "a" {
		t.Fatal(r, err)
	}
	if r, err := s.admin(adminCtx(t), req, "ListDeliveries"); err != nil || len(r.Deliveries) != 1 || r.Deliveries[0].State != pb.DeliveryState_PENDING || r.Deliveries[0].Location.Offset != 1 {
		t.Fatal(r, err)
	}
	s.deliver = ackEvent
	tickUntil(t, s, func() bool { return stateIs(s, 1, pb.DeliveryState_COMPLETED) })
}

func TestCleanupHonorsGapsPauseAndReplay(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_CONCURRENT)
	store.catalog.Topics[0].RetentionSeconds = proto.Uint32(0)
	s := openTest(t, dir, store)
	publishTest(t, s, "a")
	publishTest(t, s, "b")
	s.deliver = func(_ context.Context, _, _ string, r *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		if r.Offset == 0 {
			return &pb.DeliveryResponse{Status: status(pb.ErrorCode_MQ_BUSY, "hold")}, nil
		}
		return &pb.DeliveryResponse{Status: &pb.Status{}}, nil
	}
	s.schedule(t.Context())
	s.workers.Wait()
	s.maintain(time.Now().Add(time.Hour))
	if s.fatal != nil || !stateIs(s, 1, pb.DeliveryState_COMPLETED) || s.logs["events"][0].base != 0 {
		t.Fatal("crossed gap", s.fatal)
	}
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	if !stateIs(s, 1, pb.DeliveryState_COMPLETED) || !stateIs(s, 0, pb.DeliveryState_BLOCKED) {
		t.Fatal("snapshot lost gap")
	}
	hold := proto.Clone(s.subscription("business")).(*pb.Subscription)
	hold.Id = "second"
	hold.Paused = true
	s.catalog.Subscriptions = append(s.catalog.Subscriptions, hold)
	s.deliver = ackEvent
	r, err := s.admin(adminCtx(t), &pb.AdminRequest{OperationId: "retry", Reason: "test", ExpectedVersion: 1, SubscriptionId: "business"}, "RetryDelivery")
	if err != nil || r.Status.GetCode() != 0 {
		t.Fatal(r, err)
	}
	s.schedule(t.Context())
	s.workers.Wait()
	s.maintain(time.Now())
	if s.cursorCache[partitionKey("business", 0)] != 2 || s.logs["events"][0].base != 0 {
		t.Fatal("ignored paused subscriber", s.fatal)
	}
	hold.ReplayRanges = []*pb.ReplayRange{{StartOffset: 1, EndOffset: 1}}
	if end, _ := s.confirmed("events", 0); end != 1 {
		t.Fatal("replay did not protect range", end)
	}
	hold.Paused = false
	s.schedule(t.Context())
	s.workers.Wait()
	s.maintain(time.Now())
	if s.fatal != nil || s.logs["events"][0].base != 2 {
		t.Fatal("completed replay still pinned", s.fatal)
	}
	s.catalog.Subscriptions = nil
	publishTest(t, s, "c")
	s.maintain(time.Now().Add(24 * time.Hour))
	if s.logs["events"][0].base != 2 {
		t.Fatal("trimmed without a subscriber")
	}
}

func TestSnapshotCorruptionFailsClosed(t *testing.T) {
	for _, missing := range []bool{true, false} {
		dir := t.TempDir()
		store := fixture(pb.DeliveryMode_ORDERED)
		s := openTest(t, dir, store)
		if err := s.engine.checkpoint(time.Now()); err != nil {
			t.Fatal(err)
		}
		if err := s.Close(); err != nil {
			t.Fatal(err)
		}
		path := filepath.Join(dir, "engine", "runtime.snapshot")
		if missing {
			if err := os.Remove(path); err != nil {
				t.Fatal(err)
			}
		} else if err := os.WriteFile(path, []byte("broken"), 0600); err != nil {
			t.Fatal(err)
		}
		if reopened, err := openServer(t.Context(), dir, "owner", store); err == nil {
			reopened.Close()
			t.Fatal("reset progress")
		} else if !strings.Contains(err.Error(), "HISTORY_LOST") {
			t.Fatal(err)
		}
	}
}

func TestNotificationLogRedaction(t *testing.T) {
	for _, topic := range []string{"message.private.push.v3", "message.group.push.v2", "syspush.push.v1"} {
		m := &pb.Message{Topic: topic, Payload: []byte("private body")}
		for _, attr := range eventAttrs(m, &pb.Location{}, time.Now()) {
			if attr.Key == "body" && attr.Value.String() != "" || attr.Key == "body_encoding" && attr.Value.String() != "omitted" {
				t.Fatal("payload exposed for", topic)
			}
		}
	}
}

func TestEventLogPreview(t *testing.T) {
	for _, b := range [][]byte{bytes.Repeat([]byte("abcd"), 200), bytes.Repeat([]byte{0, 255}, 257), []byte("cleartext")} {
		m := &pb.Message{Payload: b, Headers: []*pb.HeaderKeyValue{{Key: "private", Value: "never-log"}}}
		attrs := eventAttrs(m, &pb.Location{}, time.Now())
		fields := map[string]string{}
		for _, a := range attrs {
			fields[a.Key] = a.Value.String()
			if strings.Contains(a.String(), "never-log") {
				t.Fatal("logged headers")
			}
		}
		body := []byte(fields["body"])
		if fields["body_encoding"] == "base64" {
			var err error
			body, err = base64.StdEncoding.DecodeString(string(body))
			if err != nil {
				t.Fatal(err)
			}
		}
		if !bytes.Equal(body, b[:min(len(b), 512)]) || (fields["body_truncated"] == "true") != (len(b) > 512) {
			t.Fatal("incorrect preview")
		}
	}
}

func TestPartialTrimKeepsNextSegmentAndAbsoluteCursor(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	topic := store.catalog.Topics[0]
	topic.MaxBytes = 32 << 20
	topic.RetentionSeconds = proto.Uint32(0)
	s := openTest(t, dir, store)
	data := make([]byte, 960<<10)
	for i := range 18 {
		r, err := s.Publish(adminCtx(t), &pb.PublishRequest{Message: &pb.Message{Topic: "events", EventId: fmt.Sprint(i), Payload: data}})
		if err != nil || r.GetLocation() == nil {
			t.Fatal(r, err)
		}
	}
	q := s.engine.topics[keyName("events")][0]
	ends := q.SegmentEnds()
	if len(ends) != 2 || ends[0] != 17 {
		t.Fatal(ends)
	}
	s.deliver = ackEvent
	for range 17 {
		s.schedule(t.Context())
		s.workers.Wait()
	}
	s.maintain(time.Now())
	if s.fatal != nil || q.BaseOffset() != 17 || len(s.indexes["events"]) != 1 {
		t.Fatal(s.fatal, q.BaseOffset())
	}
	size := s.bytes["events"]
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	s = openTest(t, dir, store)
	if s.bytes["events"] != size || s.cursorCache[partitionKey("business", 0)] != 17 {
		t.Fatal("lost remaining message or cursor")
	}
	msg, err := s.read(t.Context(), "events", 0, 17)
	if err != nil || msg.EventId != "17" {
		t.Fatal(err)
	}
	if r, err := s.Publish(adminCtx(t), &pb.PublishRequest{Message: msg}); err != nil || !r.Duplicate || r.Location.Offset != 17 {
		t.Fatal(r, err)
	}
	s.deliver = ackEvent
	s.schedule(t.Context())
	s.workers.Wait()
	s.maintain(time.Now())
	if s.bytes["events"] != 0 || s.logs["events"][0].base != 18 || s.fatal != nil {
		t.Fatal("tail not released", s.fatal)
	}
}
