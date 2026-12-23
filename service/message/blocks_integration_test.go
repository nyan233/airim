//go:build integration

package message

import (
	"fmt"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	cron "github.com/nyan233/airim/infra/service/cronjob/client"
	jobs "github.com/nyan233/airim/infra/service/cronjob/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

// Run only on a disposable database. Exercise the real ORM transaction and
// multiple scanner pages without changing the host clock or waiting a day.
func TestStreamExpiryDatabase(t *testing.T) {
	dbtest.Isolate(t)
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "message"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	bus := new(recordingBus)
	s.direct.bus = bus
	now := time.Now()
	target := conversationTarget{owner: now.UnixNano(), peer: now.UnixNano() - 1}
	var streamID int64
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		c, err := target.create(ctx, tx)
		if err != nil {
			return err
		}
		streamID = c.id
		for n := int64(1); n <= 67; n++ {
			row := &model.Meta{Key: key(c.id, n), ConversationId: c.id, MsgId: n, SenderId: target.owner, ClientMsgId: fmt.Sprint(n), Kind: int64(pb.Kind_KIND_MULTI_BLOCK), SentAtMs: now.Add(-streamTTL).UnixMilli(), InstallationId: "test", LastBlockId: 2}
			if n == 66 {
				row.SentAtMs = now.UnixMilli()
			}
			if n == 67 {
				row.RevokedAtMs = now.UnixMilli()
			}
			if _, err = tx.Insert(ctx, row); err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	executor := rpc.WithHeaders(ctx, rpc.Headers{FromService: "cronjob"})
	for attempt := range 2 {
		out, e := s.ExecuteCronJob(executor, &jobs.ExecuteRequest{RunId: "sweep", JobKey: "streams", JobType: cron.ExpireStreams, ExecutorCount: 1, Attempt: int32(attempt + 1), DeadlineMs: time.Now().Add(time.Minute).UnixMilli(), Params: "{}"})
		if e != nil || out.RPCError() != nil {
			t.Fatal(out, e)
		}
	}
	if len(bus.messages) != 65 {
		t.Fatalf("expected 65 private end hints, got %d", len(bus.messages))
	}
	seen := make(map[int64]bool)
	for _, m := range bus.messages {
		h := new(pb.NotificationHint)
		if proto.Unmarshal(m.Payload, h) != nil || m.EventType != blockWritten || m.PartitionKey != fmt.Sprint(target.peer) || h.PeerId != target.owner || h.GetBlockId() != 3 || h.MsgId < 1 || h.MsgId > 65 || seen[h.MsgId] {
			t.Fatalf("bad block hint %v", m)
		}
		seen[h.MsgId] = true
	}
	if len(seen) != 65 {
		t.Fatal("missing end hints")
	}
	for n := int64(1); n <= 67; n++ {
		row, err := db.First[model.Meta](ctx, s.db, eq("record_key", key(streamID, n)))
		if err != nil {
			t.Fatal(err)
		}
		closed := n <= 65
		if row.IsFinished != closed || row.FinishedNormally {
			t.Fatalf("wrong completion state for %d: %+v", n, row)
		}
		if !closed {
			continue
		}
		b, err := db.First[model.Block](ctx, s.db, eq("record_key", keyBlock(row.Key, 3)))
		if err != nil {
			t.Fatal(err)
		}
		if row.LastBlockId != 3 || b == nil || !b.IsEnd || len(b.Content) != 0 {
			t.Fatalf("invalid end block %d: %+v", n, b)
		}
	}
}
