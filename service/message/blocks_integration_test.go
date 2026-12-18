//go:build integration

package message

import (
	"fmt"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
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
	s.direct.jobs = make(chan directHint, 68)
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
				row.SentAtMs++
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
	for range 2 {
		if err = s.expireStreams(ctx, now); err != nil {
			t.Fatal(err)
		}
	}
	if len(s.direct.jobs) != 65 {
		t.Fatalf("expected 65 private end hints, got %d", len(s.direct.jobs))
	}
	seen := make(map[int64]bool)
	for range 65 {
		h := <-s.direct.jobs
		if h.kind != blockWritten || h.userID != target.peer || h.peerID != target.owner || h.blockID != 3 || h.msgID < 1 || h.msgID > 65 || seen[h.msgID] {
			t.Fatalf("invalid block hint: %+v", h)
		}
		seen[h.msgID] = true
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
