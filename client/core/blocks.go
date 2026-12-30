package core

import (
	"context"
	"errors"
	"slices"

	clientpb "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

// MessageBlocks returns the ordered content and terminal marker for one
// message in a snapshot. Block numbers are local to that message.
func MessageBlocks(chat *clientpb.ConversationState, id int64) []*msg.Block {
	var out []*msg.Block
	for _, b := range chat.GetBlocks() {
		if b.MsgId == id {
			out = append(out, b)
		}
	}
	return out
}

func forgetBlocks(chat *clientpb.ConversationState, id int64) {
	chat.Blocks = slices.DeleteFunc(chat.Blocks, func(b *msg.Block) bool { return b.MsgId == id })
	finishStream(chat, id)
}

func finishStream(chat *clientpb.ConversationState, id int64) {
	chat.PendingStreamIds = slices.DeleteFunc(chat.PendingStreamIds, func(v int64) bool { return v == id })
}

func (r *Runtime) syncBlocks(ctx context.Context, state *clientpb.RuntimeState, token string, chat *clientpb.ConversationState, entry *msg.Entry) error {
	cached := MessageBlocks(chat, entry.MsgId)
	if len(cached) > 0 && cached[len(cached)-1].Type == "end" {
		finishStream(chat, entry.MsgId)
		return nil
	}
	req := &msg.ListBlocksRequest{SessionToken: token, PeerId: chat.PeerId, GroupId: chat.GroupId, MsgId: entry.MsgId, Limit: 50}
	next := int64(len(cached))
	if r.Paged() {
		progress, err := r.pages.read(state.OwnerId, &clientpb.StoreRequest{Operation: clientpb.StoreOperation_STORE_BLOCKS, Chat: ref(chat), MessageId: entry.MsgId, AfterId: -1})
		if err != nil {
			return err
		}
		if progress.Ended {
			if slices.Contains(chat.PendingStreamIds, entry.MsgId) {
				finishStream(chat, entry.MsgId)
				return r.commit(state)
			}
			return nil
		}
		next = progress.LastBlockId + 1
	}
	for {
		if next > 0 {
			req.AfterBlockId = proto.Int64(next - 1)
		}
		page, err := invoke[*msg.BlocksResponse](ctx, r, "message/ListBlocks", req)
		if err != nil {
			return err
		}
		if len(page.Blocks) == 0 {
			if page.HasMore || page.LastBlockId >= next {
				return errors.New("message/ListBlocks returned an incomplete page")
			}
			return nil
		}
		for j, b := range page.Blocks {
			if b.GetMsgId() != entry.MsgId || b.BlockId != next || b.BlockId > page.LastBlockId {
				return errors.New("non-contiguous message block")
			}
			switch b.Type {
			case "end":
				if b.Content != nil || j != len(page.Blocks)-1 || page.HasMore || next != page.LastBlockId {
					return errors.New("invalid stream end")
				}
			case "content":
				if b.Content == nil || b.Kind == msg.Kind_KIND_UNSPECIFIED {
					return errors.New("missing block content")
				}
			default:
				return errors.New("unknown block type")
			}
			next++
		}
		if page.HasMore != (next <= page.LastBlockId) {
			return errors.New("inconsistent block cursor")
		}
		chat.Blocks = append(chat.Blocks, page.Blocks...)
		entry.LastBlockId = page.LastBlockId
		if page.Blocks[len(page.Blocks)-1].Type == "end" {
			finishStream(chat, entry.MsgId)
		}
		if err = r.commit(state); err != nil {
			return err
		}
		if !page.HasMore {
			return nil
		}
	}
}

// ReadBlocks also covers historical messages which are not in the local
// sync window. They must not advance the conversation's sync cursor.
func (r *Runtime) ReadBlocks(ctx context.Context, peer int64, group string, id int64) ([]*msg.Block, error) {
	var out []*msg.Block
	err := r.chatOperation(ctx, conversationKey{peer, group}, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil {
			return err
		}
		key := conversationKey{peer: peer, group: group}
		if !key.valid() || id <= 0 {
			return errors.New("invalid message reference")
		}
		chat := conversationFor(state, key)
		entry := &msg.Entry{MsgId: id}
		stored, err := r.lookup(state, chat, id)
		if err != nil {
			return err
		}
		if stored != nil {
			entry = stored
			if entry.RevokedAtMs > 0 {
				return errors.New("revoked message")
			}
		}
		if err = r.syncBlocks(ctx, state, token, chat, entry); err != nil {
			return err
		}
		if r.Paged() {
			records, err := r.pages.read(state.OwnerId, &clientpb.StoreRequest{Operation: clientpb.StoreOperation_STORE_BLOCKS, Chat: ref(chat), MessageId: id})
			if err != nil {
				return err
			}
			out = records.Blocks
		} else {
			out = MessageBlocks(chat, id)
		}
		return nil
	})
	return out, err
}
