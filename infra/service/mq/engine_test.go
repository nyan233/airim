package main

import (
	"context"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/nyan233/airim/infra/rpc/rpcerror"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestAcknowledgementAndCursorShareOneJournalRecord(t *testing.T) {
	s := openTest(t, t.TempDir(), fixture(pb.DeliveryMode_ORDERED))
	publishTest(t, s, "A")
	s.deliver = func(context.Context, string, string, *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		return &pb.DeliveryResponse{Status: status(rpcerror.Success, "")}, nil
	}
	tickUntil(t, s, func() bool { return stateIs(s, 0, pb.DeliveryState_COMPLETED) })
	s.mu.Lock()
	defer s.mu.Unlock()
	found := false
	for offset := uint64(0); offset < s.engine.runtime.NextOffset(); offset++ {
		msg, err := s.engine.runtime.ReadMessage(offset)
		if err != nil {
			t.Fatal(err)
		}
		batch := new(pb.StateBatch)
		if err = proto.Unmarshal(msg.Body, batch); err != nil {
			t.Fatal(err)
		}
		completed, cursor := false, false
		for _, entry := range batch.Updates {
			if entry.Key == deliveryKey("business", 0, 0) {
				d := new(pb.Delivery)
				if err = proto.Unmarshal(entry.Value, d); err != nil {
					t.Fatal(err)
				}
				completed = d.State == pb.DeliveryState_COMPLETED
			}
			cursor = cursor || entry.Key == "cursor/"+partitionKey("business", 0)
		}
		if completed {
			if !cursor {
				t.Fatal("completion and cursor were written separately")
			}
			found = true
		}
	}
	if !found {
		t.Fatal("no durable completion record")
	}
}

func TestMissingRuntimeJournalFailsInsteadOfResettingProgress(t *testing.T) {
	dir := t.TempDir()
	store := fixture(pb.DeliveryMode_ORDERED)
	s := openTest(t, dir, store)
	publishTest(t, s, "A")
	if err := s.Close(); err != nil {
		t.Fatal(err)
	}
	if err := os.Remove(filepath.Join(dir, "engine", "runtime", "queue.diskqueue.meta.dat")); err != nil {
		t.Fatal(err)
	}
	s, err := openServer(context.Background(), dir, "mq-test", store)
	if err == nil {
		_ = s.Close()
		t.Fatal("missing progress journal silently reset")
	}
	if !strings.Contains(err.Error(), "HISTORY_LOST") {
		t.Fatal(err)
	}
}
