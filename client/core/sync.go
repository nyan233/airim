package core

import (
	"cmp"
	"context"
	"errors"
	"fmt"
	"slices"
	"strings"

	clientpb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/client/pb/message"
	"github.com/nyan233/airim/client/pb/rpcerror"
	"google.golang.org/protobuf/proto"
)

type conversationKey struct {
	peer  int64
	group string
}

func (k conversationKey) valid() bool {
	return (k.peer > 0 && k.group == "") || (k.peer == 0 && k.group != "")
}

func conversationFor(state *clientpb.RuntimeState, key conversationKey) *clientpb.ConversationState {
	for _, conversation := range state.Conversations {
		if conversation.GetPeerId() == key.peer && conversation.GetGroupId() == key.group {
			return conversation
		}
	}
	conversation := &clientpb.ConversationState{PeerId: key.peer, GroupId: key.group}
	state.Conversations = append(state.Conversations, conversation)
	return conversation
}

// Host snapshots must also satisfy the strict ordering used for binary search.
func restoreMessages(chat *clientpb.ConversationState) {
	var last int64
	for _, entry := range chat.GetMessages() {
		if entry.GetMsgId() <= last {
			entries := chat.Messages
			slices.SortStableFunc(entries, func(a, b *messagepb.Entry) int { return cmp.Compare(a.GetMsgId(), b.GetMsgId()) })
			chat.Messages = nil
			mergeEntries(chat, entries...)
			break
		}
		last = entry.MsgId
	}
	// Rebuild once on restore, including for pre-upgrade snapshots.
	ended := make(map[int64]bool)
	for _, b := range chat.Blocks {
		if b.Type == "end" {
			ended[b.MsgId] = true
		}
	}
	chat.PendingStreamIds = nil
	for _, entry := range chat.Messages {
		if entry.Kind == messagepb.Kind_KIND_MULTI_BLOCK && entry.RevokedAtMs == 0 && !ended[entry.MsgId] {
			chat.PendingStreamIds = append(chat.PendingStreamIds, entry.MsgId)
		}
	}
}

func messageIndex(chat *clientpb.ConversationState, id int64) (int, bool) {
	if n := len(chat.Messages); n == 0 || id > chat.Messages[n-1].MsgId {
		return n, false
	}
	return slices.BinarySearchFunc(chat.Messages, id, func(e *messagepb.Entry, id int64) int {
		return cmp.Compare(e.MsgId, id)
	})
}

func mergeEntries(chat *clientpb.ConversationState, entries ...*messagepb.Entry) {
	for _, entry := range entries {
		if entry.GetMsgId() <= 0 || entry.MsgId < chat.FirstVisibleMsgId {
			continue
		}
		i, found := messageIndex(chat, entry.MsgId)
		if !found {
			chat.Messages = slices.Insert(chat.Messages, i, entry)
		} else if chat.Messages[i].RevokedAtMs > 0 && entry.RevokedAtMs == 0 {
			// A delayed response must never resurrect a revoked message.
			continue
		} else {
			chat.Messages[i] = entry
		}
		if entry.RevokedAtMs > 0 {
			forgetBlocks(chat, entry.MsgId)
		} else if !found && entry.Kind == messagepb.Kind_KIND_MULTI_BLOCK {
			chat.PendingStreamIds = append(chat.PendingStreamIds, entry.MsgId)
		}
	}
}

func (r *Runtime) Send(ctx context.Context, receiverID int64, content string) error {
	return r.send(ctx, conversationKey{peer: receiverID}, content)
}

func (r *Runtime) SendGroup(ctx context.Context, groupID, content string) error {
	return r.send(ctx, conversationKey{group: groupID}, content)
}

func (r *Runtime) send(ctx context.Context, key conversationKey, content string) error {
	if strings.TrimSpace(content) == "" {
		return errors.New("message requires text")
	}
	_, err := r.SendMessage(ctx, &messagepb.SendRequest{
		PeerId: key.peer, GroupId: key.group,
		Kind:    messagepb.Kind_KIND_TEXT,
		Content: &messagepb.MessageContent{Body: &messagepb.MessageContent_Text{Text: &messagepb.TextContent{Text: content}}},
	})
	return err
}

// SendMessage queues the request until the server returns a definitive result.
// An empty client_msg_id receives a freshly generated identifier.
func (r *Runtime) SendMessage(ctx context.Context, message *messagepb.SendRequest) (*messagepb.Entry, error) {
	return r.sendMessage(ctx, message, true)
}

// SendOnce makes a single attempt under a host-supplied ID. Even an
// ambiguous transport failure must not enter the background replay queue.
func (r *Runtime) SendOnce(ctx context.Context, message *messagepb.SendRequest) (*messagepb.Entry, error) {
	if message.GetClientMsgId() == "" {
		return nil, errors.New("one-shot send requires client_msg_id")
	}
	return r.sendMessage(ctx, message, false)
}

func (r *Runtime) sendMessage(ctx context.Context, message *messagepb.SendRequest, queue bool) (*messagepb.Entry, error) {
	key := conversationKey{peer: message.GetPeerId(), group: message.GetGroupId()}
	if !key.valid() || message.GetContent() == nil {
		return nil, errors.New("message requires a destination and content")
	}
	var entry *messagepb.Entry
	err := r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil {
			return err
		}
		if given := message.GetSessionToken(); given != "" && given != token {
			return ErrNoSession
		}
		id := message.GetClientMsgId()
		if id == "" {
			id, err = newID()
			if err != nil {
				return err
			}
		}
		pending := &clientpb.PendingSend{ClientMsgId: id, PeerId: key.peer, GroupId: key.group, Kind: message.GetKind(), Content: message.GetContent()}
		var existing *clientpb.PendingSend
		for _, p := range state.PendingSends {
			if sameSend(p, pending) {
				existing = p
				break
			}
		}
		if existing != nil {
			if !queue || !proto.Equal(existing, pending) {
				return serviceError(&rpcerror.RemoteError{Source: "message", Code: int32(messagepb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT), Message: "idempotency key already has different pending content"})
			}
		} else if queue {
			state.PendingSends = append(state.PendingSends, pending)
			if err := r.commit(state); err != nil {
				return err
			}
		}
		entry, err = r.sendPending(ctx, state, token, pending, queue)
		return err
	})
	return entry, err
}

func (r *Runtime) sendPending(ctx context.Context, state *clientpb.RuntimeState, token string, pending *clientpb.PendingSend, queue bool) (*messagepb.Entry, error) {
	request := &messagepb.SendRequest{
		SessionToken: token,
		PeerId:       pending.PeerId, GroupId: pending.GroupId,
		ClientMsgId: pending.ClientMsgId,
		Kind:        pending.Kind,
		Content:     pending.Content,
	}
	response, err := invoke[*messagepb.MessageResponse](ctx, r, "message/Send", request)
	entry := response.GetMessage()
	if err != nil {
		if queue && !definitiveFailure(err) {
			return nil, err
		}
	} else {
		if entry.GetMsgId() <= 0 || entry.GetClientMsgId() != pending.ClientMsgId {
			return nil, errors.New("message/Send returned an invalid message")
		}
		conversation := conversationFor(state, conversationKey{peer: pending.PeerId, group: pending.GroupId})
		mergeDelivered(conversation, entry)
	}
	state.PendingSends = slices.DeleteFunc(state.PendingSends, func(p *clientpb.PendingSend) bool {
		return sameSend(p, pending)
	})
	if err != nil {
		return nil, r.reportSendFailure(state, pending, err)
	}
	return entry, r.commit(state)
}

// Sync reconciles every server conversation with the local cache.
func (r *Runtime) Sync(ctx context.Context) error {
	return r.syncSession(ctx, "")
}

func (r *Runtime) syncSession(ctx context.Context, expectedToken string) error {
	return r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil {
			return err
		}
		if expectedToken != "" && token != expectedToken {
			return context.Canceled
		}
		for _, pending := range slices.Clone(state.PendingSends) {
			if pending.GroupId != "" && slices.ContainsFunc(state.Conversations, func(c *clientpb.ConversationState) bool { return c.GroupId == pending.GroupId && c.JoinedRevision != 0 }) {
				continue
			}
			if _, err := r.sendPending(ctx, state, token, pending, true); err != nil {
				state = r.cloneState()
				// Definitive rejections already emitted SEND_FAILED.
				if slices.ContainsFunc(state.PendingSends, func(p *clientpb.PendingSend) bool { return sameSend(p, pending) }) {
					r.emitError(err)
				}
			}
		}
		return r.syncConversations(ctx, state, token)
	})
}

func (r *Runtime) syncConversations(ctx context.Context, state *clientpb.RuntimeState, token string) error {
	var failures error
	for after := int64(0); ; {
		page, err := invoke[*messagepb.ListResponse](ctx, r, "message/ListConversations", &messagepb.ListRequest{SessionToken: token, AfterConversationId: after, Limit: 50})
		if err != nil {
			failures = errors.Join(failures, err)
			break
		}
		for _, entry := range page.GetConversations() {
			if err := r.reconcile(ctx, state, token, entry); err != nil {
				failures = errors.Join(failures, err)
				state = r.cloneState()
			}
		}
		next := page.GetNextConversationId()
		if next == 0 {
			break
		}
		if next <= after {
			failures = errors.Join(failures, errors.New("message/ListConversations returned an invalid cursor"))
			break
		}
		after = next
	}
	active := map[string]bool{}
	for after := ""; ; {
		page, err := invoke[*messagepb.ListGroupConversationsResponse](ctx, r, "message/ListGroupConversations", &messagepb.ListGroupConversationsRequest{SessionToken: token, AfterGroupId: after, Limit: 50, ScopedRevocations: true})
		if err != nil {
			return errors.Join(failures, err)
		}
		for _, entry := range page.GetConversations() {
			if err := r.reconcile(ctx, state, token, entry); err != nil {
				failures = errors.Join(failures, err)
				state = r.cloneState()
			}
		}
		for _, group := range page.Conversations {
			active[group.GroupId] = true
		}
		next := page.GetNextGroupId()
		if next == "" {
			oldChats, oldQueue := len(state.Conversations), len(state.PendingSends)
			state.Conversations = slices.DeleteFunc(state.Conversations, func(c *clientpb.ConversationState) bool { return c.GroupId != "" && !active[c.GroupId] })
			state.PendingSends = slices.DeleteFunc(state.PendingSends, func(p *clientpb.PendingSend) bool { return p.GroupId != "" && !active[p.GroupId] })
			if oldChats != len(state.Conversations) || oldQueue != len(state.PendingSends) {
				if err := r.commit(state); err != nil {
					return errors.Join(failures, err)
				}
			}
			for _, p := range slices.Clone(state.PendingSends) {
				if p.GroupId == "" {
					continue
				}
				if _, err := r.sendPending(ctx, state, token, p, true); err != nil {
					state = r.cloneState()
					if slices.ContainsFunc(state.PendingSends, func(v *clientpb.PendingSend) bool { return sameSend(v, p) }) {
						r.emitError(err)
					}
				}
			}
			return failures
		}
		if next <= after {
			return errors.Join(failures, errors.New("message/ListGroupConversations returned an invalid cursor"))
		}
		after = next
	}
}

func (r *Runtime) reconcile(ctx context.Context, state *clientpb.RuntimeState, token string, summary *messagepb.Conversation) error {
	key := conversationKey{peer: summary.GetPeerId(), group: summary.GetGroupId()}
	if !key.valid() {
		return errors.New("invalid conversation summary")
	}
	chat := conversationFor(state, key)
	if applyMembership(state, chat, summary) {
		if err := r.commit(state); err != nil {
			return err
		}
	}
	// New pages already include tombstones committed by the list snapshot.
	if err := r.syncRevocations(ctx, state, token, chat, summary.LatestRevocationSeq); err != nil {
		return err
	}
	if chat.Cursor != summary.LatestMsgId {
		if err := r.syncConversation(ctx, state, token, key); err != nil {
			return err
		}
	} else if err := r.confirmConversation(ctx, state, token, chat); err != nil {
		return err
	}
	for _, id := range slices.Clone(chat.PendingStreamIds) {
		if i, found := messageIndex(chat, id); found {
			if err := r.syncBlocks(ctx, state, token, chat, chat.Messages[i]); err != nil {
				return err
			}
		}
	}
	if key.group != "" && summary.OwnRead != nil {
		if proto.Equal(chat.OwnRead, summary.OwnRead) {
			return nil
		}
		chat.OwnRead = summary.OwnRead
		return r.commit(state)
	}
	// Private receipts also depend on the current sharing policy.
	return r.pullRead(ctx, state, token, key)
}

func (r *Runtime) confirmConversation(ctx context.Context, state *clientpb.RuntimeState, token string, chat *clientpb.ConversationState) error {
	if chat.ConfirmedCursor >= chat.Cursor {
		return nil
	}
	confirmed, err := invoke[*messagepb.CursorResponse](ctx, r, "message/ConfirmSync", &messagepb.ConfirmSyncRequest{
		SessionToken: token, PeerId: chat.PeerId, GroupId: chat.GroupId, SyncedThrough: chat.Cursor,
	})
	if err != nil {
		return err
	}
	if confirmed.GetSyncedThrough() < chat.Cursor {
		return errors.New("message/ConfirmSync returned an invalid cursor")
	}
	chat.ConfirmedCursor = chat.Cursor
	return r.commit(state)
}

func (r *Runtime) syncConversation(ctx context.Context, state *clientpb.RuntimeState, token string, key conversationKey) error {
	if !key.valid() {
		return errors.New("invalid conversation")
	}
	conversation := conversationFor(state, key)
	for {
		if err := r.confirmConversation(ctx, state, token, conversation); err != nil {
			return err
		}
		after := conversation.Cursor
		page, err := invoke[*messagepb.PageResponse](ctx, r, "message/Sync", &messagepb.SyncRequest{SessionToken: token, PeerId: key.peer, GroupId: key.group, After: &after, Limit: 50})
		if err != nil {
			return err
		}
		if len(page.GetMessages()) == 0 && !page.GetHasMore() {
			return nil
		}
		if err := validatePage(page, after); err != nil {
			return err
		}
		mergeEntries(conversation, page.Messages...)
		conversation.Cursor = page.Cursor
		if err := r.commit(state); err != nil {
			return err
		}
	}
}

func validatePage(page *messagepb.PageResponse, after int64) error {
	cursor := after
	for _, entry := range page.GetMessages() {
		if entry.GetMsgId() <= cursor {
			return fmt.Errorf("message/Sync returned out-of-order message %d after %d", entry.GetMsgId(), cursor)
		}
		cursor = entry.GetMsgId()
	}
	if cursor == after || page.GetCursor() != cursor {
		return errors.New("message/Sync returned an invalid cursor")
	}
	return nil
}

func (r *Runtime) checkRevocations(ctx context.Context, state *clientpb.RuntimeState, token string, key conversationKey, entries []*messagepb.Entry) error {
	changed, err := r.checkCachedBatch(ctx, token, conversationFor(state, key), entries)
	if err != nil || !changed {
		return err
	}
	return r.commit(state)
}

func (r *Runtime) pullRead(ctx context.Context, state *clientpb.RuntimeState, token string, key conversationKey) error {
	response, err := invoke[*messagepb.ReadResponse](ctx, r, "message/GetReadState", &messagepb.ConversationRequest{SessionToken: token, PeerId: key.peer, GroupId: key.group})
	if err != nil {
		return err
	}
	conversation := conversationFor(state, key)
	if proto.Equal(conversation.OwnRead, response.Own) && proto.Equal(conversation.PeerRead, response.Peer) {
		return nil
	}
	conversation.OwnRead, conversation.PeerRead = response.Own, response.Peer
	return r.commit(state)
}

// A new membership is a distinct visibility window, even if two snapshots
// have the same latest message ID. Drop stale sends before replaying them.
func applyMembership(state *clientpb.RuntimeState, chat *clientpb.ConversationState, c *messagepb.Conversation) bool {
	if c.GroupId == "" || c.JoinedRevision == 0 || c.JoinedRevision == chat.JoinedRevision {
		return false
	}
	if chat.JoinedRevision != 0 || c.FirstVisibleMsgId > 1 {
		if chat.JoinedRevision != 0 {
			state.PendingSends = slices.DeleteFunc(state.PendingSends, func(p *clientpb.PendingSend) bool { return p.GroupId == c.GroupId })
		}
		chat.Reset()
		chat.GroupId = c.GroupId
		chat.Cursor = max(0, c.FirstVisibleMsgId-1)
		chat.ConfirmedCursor = chat.Cursor
	}
	chat.JoinedRevision = c.JoinedRevision
	chat.JoinedAfterMsgId = c.JoinedAfterMsgId
	chat.FirstVisibleMsgId = c.FirstVisibleMsgId
	chat.OwnRead = c.OwnRead
	return true
}
