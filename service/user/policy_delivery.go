package user

import (
	"context"
	"crypto/rand"
	"fmt"
	"log/slog"
	"time"

	db "github.com/nyan233/airim/infra/service/database/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/user/client"
	"github.com/nyan233/airim/service/user/client/model"
)

func (s *Server) queuePolicyChange(ctx context.Context, tx *db.Tx, owner, peer int64) error {
	for _, id := range []int64{owner, peer} {
		var nonce [16]byte
		if _, err := rand.Read(nonce[:]); err != nil {
			return err
		}
		row := &model.PolicyOutbox{EventId: fmt.Sprintf("policy-%x", nonce), UserId: id, DueAtMs: s.now().UnixMilli()}
		if _, err := tx.Insert(ctx, row); err != nil {
			return err
		}
	}
	return nil
}

// Send an opaque invalidation to both accounts. Neither endpoint sees the block direction.
func (s *Server) StartPolicyDelivery(ctx context.Context) {
	go func() {
		ticker := time.NewTicker(time.Second)
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
			}
			var rows []model.PolicyOutbox
			limit := uint32(32)
			if err := s.orm.Select(ctx, &rows, db.Query{Where: []db.Where{{Column: "due_at_ms", Comparison: db.LessOrEqual, Value: s.now().UnixMilli()}}, Limit: &limit}); err != nil {
				slog.WarnContext(ctx, "load policy hints", "error", err)
				continue
			}
			for _, row := range rows {
				attempt, cancel := context.WithTimeout(ctx, 5*time.Second)
				err := client.PublishHint(attempt, s.mqtt, s, row.UserId, &mqttpb.Notification{EventId: row.EventId, EventType: "timeline.invalidated", SchemaVersion: 1})
				cancel()
				if err == nil {
					_, err = s.orm.Delete(ctx, &row, equals("event_id", row.EventId))
				} else {
					slog.WarnContext(ctx, "deliver policy hint", "error", err)
					_, err = s.orm.Update(ctx, &row, db.Set{"due_at_ms": s.now().Add(5 * time.Second).UnixMilli()}, equals("event_id", row.EventId))
				}
				if err != nil {
					slog.WarnContext(ctx, "update policy hint", "error", err)
				}
			}
		}
	}()
}
