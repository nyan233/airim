package message

import (
	"context"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
)

// The head and the tombstone commit with the message update. Concurrent
// revokes of different messages contend on the same head, so repeatable-read
// retries cannot publish a higher sequence ahead of an uncommitted lower one.
func recordRevocation(ctx context.Context, tx *db.Tx, row *model.Meta) error {
	where := eq("conversation_id", row.ConversationId)
	head, err := db.First[model.RevocationHead](ctx, tx, where)
	if err != nil {
		return err
	}
	seq := int64(1)
	if head == nil {
		_, err = tx.Insert(ctx, &model.RevocationHead{ConversationId: row.ConversationId, Seq: seq})
	} else {
		seq = head.Seq + 1
		_, err = tx.Update(ctx, head, db.Set{"seq": seq}, where)
	}
	if err != nil {
		return err
	}
	_, err = tx.Insert(ctx, &model.Revocation{
		Key: row.Key, ConversationId: row.ConversationId, Seq: seq,
		MsgId: row.MsgId, RevokedAtMs: row.RevokedAtMs,
	})
	return err
}

func listRevocations(ctx context.Context, tx *db.Tx, id, after, firstVisible int64, res *pb.StatusResponse) error {
	limit := uint32(100)
	var rows []model.Revocation
	if err := tx.Select(ctx, &rows, db.Query{
		Where: []db.Where{eq("conversation_id", id), rangeWhere("seq", db.Greater, after)},
		Order: []db.Order{{Column: "seq"}}, Limit: &limit,
	}); err != nil {
		return err
	}
	if firstVisible > 1 {
		res.ScannedThrough = &after
	}
	for _, row := range rows {
		after = row.Seq
		if row.MsgId < firstVisible {
			continue
		}
		res.Messages = append(res.Messages, &pb.EntryStatus{
			MsgId: row.MsgId, RevokedAtMs: row.RevokedAtMs, RevocationSeq: row.Seq,
		})
	}
	return nil
}
