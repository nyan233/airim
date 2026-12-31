package core

import (
	"context"
	"errors"

	clientpb "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

func applyRevocation(chat *clientpb.ConversationState, status *msg.EntryStatus) {
	if i, found := messageIndex(chat, status.MsgId); found {
		entry := chat.Messages[i]
		entry.RevokedAtMs, entry.Content = status.RevokedAtMs, nil
	}
	forgetBlocks(chat, status.MsgId)
}

func (r *Runtime) revokeStored(chat *clientpb.ConversationState, status *msg.EntryStatus) {
	if r.Paged() {
		r.pages.revoked = append(r.pages.revoked, &clientpb.StoreRevocation{Chat: ref(chat), MessageId: status.MsgId, RevokedAtMs: status.RevokedAtMs})
	}
	applyRevocation(chat, status)
}

// Validate the whole response before changing any entries. A failed batch
// can then be retried without discarding earlier, successful batches.
func (r *Runtime) checkCachedBatch(ctx context.Context, token string, chat *clientpb.ConversationState, batch []*msg.Entry) (bool, error) {
	ids := make([]int64, 0, len(batch))
	for _, entry := range batch {
		if entry.GetRevokedAtMs() == 0 {
			ids = append(ids, entry.GetMsgId())
		}
	}
	if len(ids) == 0 {
		return false, nil
	}
	page, err := invoke[*msg.StatusResponse](ctx, r, "message/CheckStatus", &msg.CheckStatusRequest{
		SessionToken: token, PeerId: chat.PeerId, GroupId: chat.GroupId, MsgIds: ids,
	})
	if err != nil {
		return false, err
	}
	if len(page.GetMessages()) != len(ids) {
		return false, errors.New("incomplete message/CheckStatus response")
	}
	for i, status := range page.Messages {
		if status.GetMsgId() != ids[i] || status.GetRevokedAtMs() < 0 {
			return false, errors.New("invalid message/CheckStatus response")
		}
	}
	changed := false
	for _, status := range page.Messages {
		if status.RevokedAtMs > 0 {
			r.revokeStored(chat, status)
			changed = true
		}
	}
	return changed, nil
}

// Cached entries may predate the log. Check them once, retaining the
// original log position across timeouts. Old servers have no position and
// require a fresh ID check on every sync.
func (r *Runtime) baselineRevocations(ctx context.Context, state *clientpb.RuntimeState, token string, chat *clientpb.ConversationState, head *int64) error {
	if r.Paged() {
		reset := head == nil && (chat.RevocationSeq != nil || chat.RevocationCheckNextId != 0)
		next := int64(1)
		if head != nil && chat.RevocationSeq != nil && *head >= chat.GetRevocationSeq() && chat.RevocationCheckNextId > 0 {
			next = chat.RevocationCheckNextId
		} else {
			chat.RevocationSeq = head
		}
		for {
			rows, err := r.pages.read(state.OwnerId, &clientpb.StoreRequest{Operation: clientpb.StoreOperation_STORE_BASELINE, Chat: ref(chat), AfterId: next})
			if err != nil {
				return err
			}
			changed, err := r.checkCachedBatch(ctx, token, chat, rows.Entries)
			if err != nil {
				return err
			}
			last := len(rows.Entries) < 100
			chat.RevocationCheckNextId = 0
			if !last {
				next = rows.Entries[len(rows.Entries)-1].MsgId + 1
				if next <= 0 {
					last = true
				} else if head != nil {
					chat.RevocationCheckNextId = next
				}
			}
			if changed || head != nil || reset {
				if err = r.commit(state); err != nil {
					return err
				}
				reset = false
			}
			if last {
				return nil
			}
		}
	}
	previous := chat.RevocationSeq
	start := 0
	if head != nil && previous != nil && *head >= *previous && chat.RevocationCheckNextId > 0 {
		start, _ = messageIndex(chat, chat.RevocationCheckNextId)
	} else {
		chat.RevocationSeq = head
	}
	chat.RevocationCheckNextId = 0
	dirty := len(chat.Messages) > 0 && (head != nil || previous != nil)
	for i := start; i < len(chat.Messages); i += 100 {
		batch := chat.Messages[i:min(i+100, len(chat.Messages))]
		changed, err := r.checkCachedBatch(ctx, token, chat, batch)
		if err != nil {
			if !dirty || i == start {
				return err
			}
			if head != nil {
				chat.RevocationCheckNextId = batch[0].MsgId
			}
			return errors.Join(err, r.commit(state))
		}
		dirty = dirty || changed
	}
	if dirty {
		return r.commit(state)
	}
	return nil
}

func (r *Runtime) syncRevocations(ctx context.Context, state *clientpb.RuntimeState, token string, chat *clientpb.ConversationState, head *int64) error {
	if head != nil && *head < 0 {
		return errors.New("invalid message revocation sequence")
	}
	if head == nil || chat.RevocationSeq == nil || *head < chat.GetRevocationSeq() || chat.RevocationCheckNextId > 0 {
		if err := r.baselineRevocations(ctx, state, token, chat, head); err != nil || head == nil {
			return err
		}
	}

	for chat.GetRevocationSeq() < *head {
		after := chat.GetRevocationSeq()
		page, err := invoke[*msg.StatusResponse](ctx, r, "message/CheckStatus", &msg.CheckStatusRequest{
			SessionToken: token, PeerId: chat.PeerId, GroupId: chat.GroupId, AfterRevocationSeq: chat.RevocationSeq,
		})
		if err != nil {
			return err
		}
		scoped := page.ScannedThrough != nil
		end := page.GetScannedThrough()
		if len(page.Messages) > 100 || (!scoped && len(page.Messages) == 0) ||
			scoped && (chat.FirstVisibleMsgId <= 1 || end <= after || end-after > 100) {
			return errors.New("invalid message revocation page")
		}
		for _, change := range page.Messages {
			seq := change.GetRevocationSeq()
			if seq <= after || scoped && seq > end || !scoped && seq != after+1 || change.GetMsgId() < max(1, chat.FirstVisibleMsgId) || change.GetRevokedAtMs() <= 0 {
				return errors.New("invalid message revocation sequence")
			}
			after = seq
		}
		if scoped {
			after = end
		}
		for _, change := range page.Messages {
			r.revokeStored(chat, change)
		}
		// Save the page and its exact position together. A rejected snapshot
		// or a lost response will retry from the last accepted page.
		chat.RevocationSeq = proto.Int64(after)
		if err := r.commit(state); err != nil {
			return err
		}
	}
	return nil
}
