package core

import (
	"context"
	"errors"
	"fmt"

	clientpb "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
)

// A watermark is a wake-up signal. Never copy it into a local or remote cursor.
func (r *Runtime) handleConversationUpdates(ctx context.Context, token string, event *clientpb.RuntimeEvent, updates []*msg.ConversationUpdate) (*clientpb.RuntimeEvent, error) {
	if len(updates) > 500 {
		return nil, errors.New("too many MQTT conversation updates")
	}
	seen := map[int64]bool{}
	for _, u := range updates {
		if u.GetPeerId() <= 0 || u.ConversationId <= 0 || u.LastMsgId <= 0 || seen[u.PeerId] {
			return nil, errors.New("invalid MQTT conversation updates")
		}
		seen[u.PeerId] = true
	}
	var events, notices []*clientpb.RuntimeEvent
	before := make(map[int64]int64)
	err := r.withPublishedState(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		if state.GetSession().GetSessionToken() != token {
			return context.Canceled
		}
		keys := make([]conversationKey, 0, len(updates))
		for _, u := range updates {
			keys = append(keys, conversationKey{peer: u.PeerId})
		}
		state = r.editChats(state, keys...)
		var pending, changed []*msg.ConversationUpdate
		needsCommit := false
		for _, u := range updates {
			chat := conversationFor(state, conversationKey{peer: u.PeerId})
			if chat.Cursor >= u.LastMsgId {
				continue
			}
			before[u.PeerId] = chat.Cursor
			changed = append(changed, u)
			if applyPushedEntries(state, chat, u.LastMsgId, u.Entries) {
				needsCommit = true
			}
			if chat.Cursor < u.LastMsgId {
				pending = append(pending, u)
			}
		}
		if needsCommit {
			if err := r.commit(state); err != nil {
				return err
			}
		}
		for len(pending) > 0 {
			n := min(50, len(pending))
			if err := r.syncPeers(ctx, state, token, pending[:n]); err != nil {
				return err
			}
			pending = pending[n:]
		}
		for _, u := range changed {
			chat := conversationFor(state, conversationKey{peer: u.PeerId})
			id := event.EventId
			if len(updates) > 1 {
				id = fmt.Sprintf("%s-%d", id, u.ConversationId)
			}
			notification := &clientpb.RuntimeEvent{Kind: event.Kind, EventId: id, Notification: event.Notification, PeerId: u.PeerId, MessageId: u.LastMsgId}
			entry, err := r.lookup(state, chat, u.LastMsgId)
			if err != nil {
				return err
			}
			if entry != nil {
				if entry.Kind == msg.Kind_KIND_MULTI_BLOCK && entry.RevokedAtMs == 0 {
					if err := r.syncBlocks(ctx, state, token, chat, entry); err != nil {
						return err
					}
					notification.Blocks = MessageBlocks(chat, entry.MsgId)
				}
				notification.Message = entry
			}
			n, err := r.notice(state, chat, notification, before[u.PeerId])
			if err != nil {
				return err
			}
			if n != nil {
				notices = append(notices, n)
			}
			events = append(events, notification)
		}
		return nil
	})
	if err != nil || len(events) == 0 {
		return nil, err
	}
	// Preserve the original per-conversation contract of RuntimeEvent.
	for _, e := range events[:len(events)-1] {
		r.emitForSession(token, e)
	}
	for _, n := range notices {
		r.emitForSession(token, n)
	}
	return events[len(events)-1], nil
}

func (r *Runtime) syncPeers(ctx context.Context, state *clientpb.RuntimeState, token string, updates []*msg.ConversationUpdate) error {
	positions := make([]*msg.SyncPosition, 0, len(updates))
	for _, u := range updates {
		chat := conversationFor(state, conversationKey{peer: u.PeerId})
		positions = append(positions, &msg.SyncPosition{PeerId: u.PeerId, After: chat.Cursor, ConfirmAfter: chat.ConfirmedCursor < chat.Cursor})
	}
	for len(positions) > 0 {
		resp, err := invoke[*msg.BatchSyncResponse](ctx, r, "message/BatchSync", &msg.BatchSyncRequest{SessionToken: token, Positions: positions})
		if err != nil {
			return err
		}
		if len(resp.GetPages()) != len(positions) {
			return errors.New("incomplete message/BatchSync response")
		}
		var next []*msg.SyncPosition
		for i, pos := range positions {
			result := resp.Pages[i]
			if result.GetPeerId() != pos.PeerId || result.Page == nil {
				return errors.New("invalid message/BatchSync peer")
			}
			chat := conversationFor(state, conversationKey{peer: pos.PeerId})
			page := result.Page
			if err := page.GetStatus().RPCError(); err != nil {
				return err
			}
			if pos.ConfirmAfter {
				chat.ConfirmedCursor = pos.After
			}
			if len(page.Messages) == 0 && !page.HasMore {
				if page.Cursor != pos.After {
					return errors.New("message/BatchSync advanced an empty page")
				}
				continue
			}
			if err := validatePage(page, pos.After); err != nil {
				return err
			}
			mergeEntries(chat, page.Messages...)
			chat.Cursor = page.Cursor
			next = append(next, &msg.SyncPosition{PeerId: pos.PeerId, After: page.Cursor, ConfirmAfter: true})
		}
		// The next request combines acknowledgements of this saved page with
		// the next read. A failed local save never acknowledges these entries.
		if err := r.commit(state); err != nil {
			return err
		}
		// The host may have joined an already received out-of-order suffix.
		for _, pos := range next {
			pos.After = conversationFor(state, conversationKey{peer: pos.PeerId}).Cursor
		}
		positions = next
	}
	return nil
}
