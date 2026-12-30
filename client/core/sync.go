package core

import (
	"cmp"
	"context"
	"errors"
	"fmt"
	"slices"
	"strings"
	"time"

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

type sendID struct {
	token string
	conversationKey
	id     string
	joined int64
}
type sendFlight struct {
	done    chan struct{}
	request *clientpb.PendingSend
	entry   *messagepb.Entry
	err     error
}

func (r *Runtime) sendMessage(ctx context.Context, m *messagepb.SendRequest, queue bool) (*messagepb.Entry, error) {
	key := conversationKey{peer: m.GetPeerId(), group: m.GetGroupId()}
	if !key.valid() || m.GetContent() == nil {
		return nil, errors.New("message requires a destination and content")
	}
	id := m.ClientMsgId
	if id == "" {
		var err error
		if id, err = newID(); err != nil {
			return nil, err
		}
	}
	p := &clientpb.PendingSend{ClientMsgId: id, PeerId: key.peer, GroupId: key.group, Kind: m.Kind, Content: m.Content}
	return r.deliver(ctx, m.SessionToken, p, queue, false)
}

// Serialize outbox changes, never the network round trip. A foreground submit
// and a reconnect may meet here; only the owner of the flight does the RPC.
func (r *Runtime) deliver(ctx context.Context, expected string, p *clientpb.PendingSend, queue, replay bool) (*messagepb.Entry, error) {
	var key sendID
	var flight *sendFlight
	owner := false
	err := r.chatOperation(ctx, conversationKey{p.PeerId, p.GroupId}, func(_ context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil {
			return err
		}
		if expected != "" && expected != token {
			return ErrNoSession
		}
		key = sendID{token: token, conversationKey: conversationKey{p.PeerId, p.GroupId}, id: p.ClientMsgId}
		if key.group != "" {
			for _, chat := range state.Conversations {
				if chat.GroupId == key.group {
					key.joined = chat.JoinedRevision
					break
				}
			}
		}
		prior := slices.IndexFunc(state.PendingSends, func(x *clientpb.PendingSend) bool { return sameSend(x, p) })
		if replay && prior < 0 {
			return nil
		}
		if prior >= 0 && r.Paged() {
			saved, err := r.pending(state, state.PendingSends[prior])
			if err != nil {
				return err
			}
			if replay {
				p = saved
			}
			if !proto.Equal(saved, p) {
				return serviceError(&rpcerror.RemoteError{Source: "message", Code: int32(messagepb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT), Message: "idempotency key already has different pending content"})
			}
		}
		flight = r.sending[key]
		if prior >= 0 && (!queue || !r.Paged() && !proto.Equal(state.PendingSends[prior], p)) || flight != nil && (!queue || !proto.Equal(flight.request, p)) {
			return serviceError(&rpcerror.RemoteError{Source: "message", Code: int32(messagepb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT), Message: "idempotency key already has different pending content"})
		}
		if flight != nil {
			return nil
		}
		if queue && prior < 0 {
			state.PendingSends = append(state.PendingSends, p)
			if err := r.commit(state); err != nil {
				return err
			}
		}
		if r.sending == nil {
			r.sending = make(map[sendID]*sendFlight)
		}
		r.mu.Lock()
		if r.ctx.Err() != nil {
			r.mu.Unlock()
			return ErrClosed
		}
		r.worker.Add(1)
		r.mu.Unlock()
		flight = &sendFlight{request: p, done: make(chan struct{})}
		r.sending[key] = flight
		owner = true
		return nil
	})
	if err != nil || flight == nil {
		return nil, err
	}
	if !owner {
		if replay {
			return nil, nil
		}
		select {
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-flight.done:
			return proto.CloneOf(flight.entry), flight.err
		}
	}
	defer r.worker.Done()
	defer func() {
		r.op.Lock()
		delete(r.sending, key)
		close(flight.done)
		r.op.Unlock()
	}()
	flight.entry, flight.err = r.sendPending(ctx, key, p, queue)
	return flight.entry, flight.err
}

func (r *Runtime) sendPending(ctx context.Context, key sendID, pending *clientpb.PendingSend, queue bool) (*messagepb.Entry, error) {
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	stop := context.AfterFunc(r.ctx, cancel)
	defer stop()
	request := &messagepb.SendRequest{SessionToken: key.token, PeerId: key.peer, GroupId: key.group, ClientMsgId: key.id, Kind: pending.Kind, Content: pending.Content}
	response, err := invoke[*messagepb.MessageResponse](ctx, r, "message/Send", request)
	entry := response.GetMessage()
	if err == nil && (entry.GetMsgId() <= 0 || entry.GetClientMsgId() != key.id) {
		err = errors.New("message/Send returned an invalid message")
	}
	// A timeout retains the original request, unless sync already saw its echo.
	// Always merge into the latest snapshot, never the copy from before the RPC.
	result := r.chatOperation(context.WithoutCancel(ctx), key.conversationKey, func(_ context.Context, state *clientpb.RuntimeState) error {
		if state.GetSession().GetSessionToken() != key.token {
			return ErrNoSession
		}
		if r.Paged() && (err != nil || key.group != "") {
			res, readErr := r.pages.read(state.OwnerId, &clientpb.StoreRequest{Operation: clientpb.StoreOperation_STORE_ECHO,
				Chat: &clientpb.StoreChat{PeerId: key.peer, GroupId: key.group, JoinedRevision: key.joined}, ClientMsgId: key.id})
			if readErr != nil {
				return readErr
			}
			if len(res.Entries) == 1 {
				entry, err = res.Entries[0], nil
				return nil
			}
		}
		if key.group != "" {
			// A sync can remove the queued request on leave or rejoin. The
			// old response must not re-create that membership's conversation.
			if queue && !slices.ContainsFunc(state.PendingSends, func(p *clientpb.PendingSend) bool { return sameSend(p, pending) }) {
				return context.Canceled
			}
			if key.joined != 0 && !slices.ContainsFunc(state.Conversations, func(c *clientpb.ConversationState) bool {
				return c.GroupId == key.group && c.JoinedRevision == key.joined
			}) {
				return context.Canceled
			}
		}
		if err != nil {
			for _, chat := range state.Conversations {
				if chat.PeerId != key.peer || chat.GroupId != key.group {
					continue
				}
				for _, saved := range chat.Messages {
					if saved.SenderId == state.OwnerId && saved.ClientMsgId == key.id {
						entry = saved
						err = nil
						break
					}
				}
				break
			}
			if err != nil && queue && !definitiveFailure(err) {
				return err
			}
		}
		state.PendingSends = slices.DeleteFunc(state.PendingSends, func(p *clientpb.PendingSend) bool { return sameSend(p, pending) })
		if err != nil {
			return r.reportSendFailure(state, pending, err)
		}
		mergeDelivered(conversationFor(state, key.conversationKey), entry)
		return r.commit(state)
	})
	if result != nil {
		return nil, result
	}
	return entry, nil
}

const receiptRepairEvery = 10 * time.Minute

func (r *Runtime) Sync(ctx context.Context) error {
	return r.syncWithReads(ctx, "", false)
}

func (r *Runtime) syncWithReads(ctx context.Context, expectedToken string, force bool) error {
	r.mu.Lock()
	if r.ctx.Err() != nil {
		r.mu.Unlock()
		return ErrClosed
	}
	r.worker.Add(1)
	defer r.worker.Done()
	token, err := sessionToken(r.state)
	if err != nil || expectedToken != "" && token != expectedToken {
		r.mu.Unlock()
		if err != nil {
			return err
		}
		return context.Canceled
	}
	// Reserve the sweep before releasing the lock: the UI and MQTT workers
	// can both start a reconciliation at the same time.
	now := time.Now()
	checkReads := !r.Paged() || force || r.readCheck.IsZero() || now.Sub(r.readCheck) >= receiptRepairEvery
	if checkReads {
		r.readCheck = now
	}
	pending := slices.Clone(r.state.PendingSends)
	known := map[string]int64{}
	for _, c := range r.state.Conversations {
		if c.GroupId != "" {
			known[c.GroupId] = c.JoinedRevision
		}
	}
	for _, p := range pending {
		if p.GroupId != "" {
			if _, ok := known[p.GroupId]; !ok {
				known[p.GroupId] = 0
			}
		}
	}
	r.mu.Unlock()
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	stop := context.AfterFunc(r.ctx, cancel)
	defer stop()
	var groups []*clientpb.PendingSend
	for _, p := range pending {
		if p.GroupId != "" && known[p.GroupId] != 0 {
			groups = append(groups, p)
		} else {
			r.replay(ctx, token, p)
		}
	}
	err = r.syncConversations(ctx, token, known, groups, checkReads)
	if err != nil && checkReads {
		r.mu.Lock()
		if r.readCheck == now {
			r.readCheck = time.Time{}
		}
		r.mu.Unlock()
	}
	return err
}

func (r *Runtime) replay(ctx context.Context, token string, p *clientpb.PendingSend) {
	if _, err := r.deliver(ctx, token, p, true, true); err != nil {
		// Definitive rejections already emitted SEND_FAILED.
		if slices.ContainsFunc(r.cloneState().PendingSends, func(x *clientpb.PendingSend) bool { return sameSend(x, p) }) {
			r.emitErrorForSession(token, err)
		}
	}
}

func (r *Runtime) syncConversations(ctx context.Context, token string, known map[string]int64, groups []*clientpb.PendingSend, checkReads bool) error {
	var failures error
	apply := func(entries []*messagepb.Conversation) error {
		for _, summary := range entries {
			if err := r.reconcile(ctx, token, summary, checkReads); err != nil {
				if errors.Is(err, context.Canceled) || errors.Is(err, ErrClosed) {
					return err
				}
				failures = errors.Join(failures, err)
			}
		}
		return nil
	}
	for after := int64(0); ; {
		page, err := invoke[*messagepb.ListResponse](ctx, r, "message/ListConversations", &messagepb.ListRequest{SessionToken: token, AfterConversationId: after, Limit: 50})
		if err != nil {
			failures = errors.Join(failures, err)
			break
		}
		if err := apply(page.GetConversations()); err != nil {
			return errors.Join(failures, err)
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
		if err := apply(page.GetConversations()); err != nil {
			return errors.Join(failures, err)
		}
		for _, group := range page.Conversations {
			active[group.GroupId] = true
		}
		next := page.GetNextGroupId()
		if next == "" {
			// Prune only memberships seen at the beginning of this sync. New
			// submissions can arrive while listing pages outside the state lock.
			for id := range active {
				delete(known, id)
			}
			if len(known) > 0 {
				if err := r.operation(ctx, func(_ context.Context, state *clientpb.RuntimeState) error {
					if state.GetSession().GetSessionToken() != token {
						return context.Canceled
					}
					oldChats, oldQueue := len(state.Conversations), len(state.PendingSends)
					state.Conversations = slices.DeleteFunc(state.Conversations, func(c *clientpb.ConversationState) bool {
						expected, stale := known[c.GroupId]
						if stale && expected != c.JoinedRevision {
							delete(known, c.GroupId)
							return false
						}
						return stale
					})
					state.PendingSends = slices.DeleteFunc(state.PendingSends, func(p *clientpb.PendingSend) bool { _, stale := known[p.GroupId]; return stale })
					if oldChats != len(state.Conversations) || oldQueue != len(state.PendingSends) {
						return r.commit(state)
					}
					return nil
				}); err != nil {
					return errors.Join(failures, err)
				}
			}
			for _, p := range groups {
				if active[p.GroupId] {
					r.replay(ctx, token, p)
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

// A full resync can take many round trips. Read from a published (immutable)
// snapshot, then apply each answer to the current state, never to a stale copy.
func (r *Runtime) reconcile(ctx context.Context, token string, summary *messagepb.Conversation, checkReads bool) error {
	key := conversationKey{peer: summary.GetPeerId(), group: summary.GetGroupId()}
	if !key.valid() {
		return errors.New("invalid conversation summary")
	}
	r.mu.Lock()
	snapshot := r.state
	var chat *clientpb.ConversationState
	if r.Paged() {
		if i, ok := r.pages.positions[key]; ok {
			chat = snapshot.Conversations[i]
		}
	}
	r.mu.Unlock()
	if snapshot.GetSession().GetSessionToken() != token {
		return context.Canceled
	}
	if !r.Paged() {
		for _, c := range snapshot.Conversations {
			if c.PeerId == key.peer && c.GroupId == key.group {
				chat = c
				break
			}
		}
	}
	newChat := chat == nil
	// Network I/O for normal message pages, receipts and read state is outside
	// the writer. Membership changes and revocation baselines are coordinated.
	update := func(apply func(*clientpb.RuntimeState, *clientpb.ConversationState) error) error {
		return r.chatOperation(ctx, key, func(_ context.Context, state *clientpb.RuntimeState) error {
			if state.GetSession().GetSessionToken() != token {
				return context.Canceled
			}
			c := conversationFor(state, key)
			if c.JoinedRevision != chat.GetJoinedRevision() {
				return context.Canceled
			}
			chat = c
			return apply(state, c)
		})
	}
	head := summary.LatestRevocationSeq
	if chat == nil || chat.RevocationSeq == nil || head == nil || *head != chat.GetRevocationSeq() || chat.RevocationCheckNextId != 0 || summary.JoinedRevision != chat.JoinedRevision {
		if err := update(func(state *clientpb.RuntimeState, c *clientpb.ConversationState) error {
			if applyMembership(state, c, summary) {
				if err := r.commit(state); err != nil {
					return err
				}
			}
			return r.syncRevocations(ctx, state, token, c, head)
		}); err != nil {
			return err
		}
	}
	// Keep the baseline for a brand new conversation until its first page
	// is durable. A concurrent Send may already have filled some of the gap.
	baseline := chat.RevocationSeq
	pull := chat.Cursor != summary.LatestMsgId
	for {
		after := chat.Cursor
		if chat.ConfirmedCursor < after {
			if err := r.confirmThrough(ctx, token, key, after); err != nil {
				return err
			}
			if err := update(func(state *clientpb.RuntimeState, c *clientpb.ConversationState) error {
				if c.ConfirmedCursor >= after {
					return nil
				}
				if c.Cursor < after {
					return context.Canceled
				}
				c.ConfirmedCursor = after
				return r.commit(state)
			}); err != nil {
				return err
			}
		}
		if !pull {
			break
		}
		after = chat.Cursor
		page, err := r.fetchPage(ctx, token, key, after)
		if err != nil {
			return err
		}
		if len(page.GetMessages()) == 0 {
			break
		}
		if err = update(func(state *clientpb.RuntimeState, c *clientpb.ConversationState) error {
			if c.Cursor != after {
				return nil
			}
			if c.RevocationSeq == nil {
				c.RevocationSeq = baseline
			}
			c.Cursor = page.Cursor
			// This page may close a gap in front of a concurrently confirmed send.
			mergeDelivered(c, page.Messages...)
			return r.commit(state)
		}); err != nil {
			return err
		}
	}
	if len(chat.PendingStreamIds) > 0 {
		if err := update(func(state *clientpb.RuntimeState, c *clientpb.ConversationState) error {
			for _, id := range slices.Clone(c.PendingStreamIds) {
				entry, err := r.lookup(state, c, id)
				if err != nil {
					return err
				}
				if entry != nil {
					if err := r.syncBlocks(ctx, state, token, c, entry); err != nil {
						return err
					}
				}
			}
			return nil
		}); err != nil {
			return err
		}
	}
	own, peer := summary.OwnRead, chat.PeerRead
	if key.group == "" && !checkReads && !newChat {
		// Read events and successful MarkRead replies own the cached state.
		// A directory fetched before either of those may already be stale.
		return nil
	}
	if key.group == "" || own == nil {
		res, err := invoke[*messagepb.ReadResponse](ctx, r, "message/GetReadState", &messagepb.ConversationRequest{
			SessionToken: token, PeerId: key.peer, GroupId: key.group})
		if err != nil {
			return err
		}
		own, peer = res.Own, res.Peer
	}
	if proto.Equal(chat.OwnRead, own) && proto.Equal(chat.PeerRead, peer) {
		return nil
	}
	before := chat
	return update(func(state *clientpb.RuntimeState, c *clientpb.ConversationState) error {
		if !proto.Equal(c.OwnRead, before.OwnRead) || !proto.Equal(c.PeerRead, before.PeerRead) {
			return nil
		}
		c.OwnRead, c.PeerRead = own, peer
		if c.RevocationSeq == nil {
			c.RevocationSeq = baseline
		}
		return r.commit(state)
	})
}

func (r *Runtime) confirmThrough(ctx context.Context, token string, key conversationKey, through int64) error {
	confirmed, err := invoke[*messagepb.CursorResponse](ctx, r, "message/ConfirmSync", &messagepb.ConfirmSyncRequest{
		SessionToken: token, PeerId: key.peer, GroupId: key.group, SyncedThrough: through})
	if err != nil {
		return err
	}
	if confirmed.GetSyncedThrough() < through {
		return errors.New("message/ConfirmSync returned an invalid cursor")
	}
	return nil
}

func (r *Runtime) fetchPage(ctx context.Context, token string, key conversationKey, after int64) (*messagepb.PageResponse, error) {
	page, err := invoke[*messagepb.PageResponse](ctx, r, "message/Sync", &messagepb.SyncRequest{
		SessionToken: token, PeerId: key.peer, GroupId: key.group, After: &after, Limit: 50})
	if err != nil {
		return nil, err
	}
	if len(page.GetMessages()) == 0 && !page.GetHasMore() {
		return nil, nil
	}
	if err = validatePage(page, after); err != nil {
		return nil, err
	}
	return page, nil
}

func (r *Runtime) confirmConversation(ctx context.Context, state *clientpb.RuntimeState, token string, chat *clientpb.ConversationState) error {
	if chat.ConfirmedCursor >= chat.Cursor {
		return nil
	}
	if err := r.confirmThrough(ctx, token, conversationKey{chat.PeerId, chat.GroupId}, chat.Cursor); err != nil {
		return err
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
		page, err := r.fetchPage(ctx, token, key, after)
		if err != nil || page == nil {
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
	return r.applyRead(state, key, response)
}

// The response to MarkRead has the same authority as a read-event pull.
// Absence of peer state clears an old receipt when sharing is disabled.
func (r *Runtime) applyRead(state *clientpb.RuntimeState, key conversationKey, response *messagepb.ReadResponse) error {
	if !key.valid() || response == nil {
		return errors.New("invalid read result")
	}
	conversation := conversationFor(state, key)
	if proto.Equal(conversation.OwnRead, response.Own) && proto.Equal(conversation.PeerRead, response.Peer) {
		return nil
	}
	conversation.OwnRead, conversation.PeerRead = proto.CloneOf(response.Own), proto.CloneOf(response.Peer)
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
