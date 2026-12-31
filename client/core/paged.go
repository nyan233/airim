package core

import (
	"errors"
	"fmt"
	"slices"

	pb "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

// PagedStore is a local host contract. Reads are bounded and writes execute
// under Runtime.op. The callback may not re-enter this runtime.
type PagedStore struct {
	Epoch, Revision int64
	Exchange        func(*pb.StoreRequest) (*pb.StoreReply, error)
}

type pageState struct {
	PagedStore
	positions map[conversationKey]int // published together with Runtime.state
	edit      *chatEdit               // guarded by Runtime.op
	tx        int64
	revoked   []*pb.StoreRevocation
	history   *pb.StoreRequest // scoped to one commit under Runtime.op
}

func (r *Runtime) Paged() bool { return r.pages != nil }

func ref(c *pb.ConversationState) *pb.StoreChat {
	return &pb.StoreChat{PeerId: c.PeerId, GroupId: c.GroupId, JoinedRevision: c.JoinedRevision}
}
func (p *pageState) read(owner int64, q *pb.StoreRequest) (*pb.StoreReply, error) {
	q.OwnerId, q.Epoch = owner, p.Epoch
	result, err := p.Exchange(q)
	if err != nil {
		return nil, err
	}
	if result == nil || result.Rejected || result.Conflict {
		return nil, errors.New("host refused message read")
	}
	return result, nil
}

func (r *Runtime) lookup(state *pb.RuntimeState, c *pb.ConversationState, id int64) (*msg.Entry, error) {
	if i, ok := messageIndex(c, id); ok {
		return c.Messages[i], nil
	}
	if !r.Paged() {
		return nil, nil
	}
	found, err := r.pages.read(state.OwnerId, &pb.StoreRequest{Operation: pb.StoreOperation_STORE_MESSAGE, Chat: ref(c), MessageId: id})
	if err != nil || len(found.Entries) == 0 {
		return nil, err
	}
	if len(found.Entries) != 1 || found.Entries[0].MsgId != id {
		return nil, errors.New("wrong stored message")
	}
	return found.Entries[0], nil
}

func (r *Runtime) pending(state *pb.RuntimeState, stub *pb.PendingSend) (*pb.PendingSend, error) {
	if !r.Paged() || stub.Content != nil {
		return stub, nil
	}
	found, err := r.pages.read(state.OwnerId, &pb.StoreRequest{Operation: pb.StoreOperation_STORE_PENDING, Chat: &pb.StoreChat{PeerId: stub.PeerId, GroupId: stub.GroupId}, ClientMsgId: stub.ClientMsgId})
	if err != nil {
		return nil, err
	}
	if found.Pending == nil || found.Pending.Content == nil || !sameSend(found.Pending, stub) {
		return nil, errors.New("missing pending message")
	}
	return found.Pending, nil
}

// The operation's message and block slices contain only new records. Never
// publish those slices in the compact state used by subsequent operations.
func (r *Runtime) persist(state *pb.RuntimeState, event *pb.RuntimeEvent) (bool, error) {
	if r.pages == nil {
		return r.accept(state, event)
	}
	// Pages already discard bodies after the host commits them. The flag
	// applies only to the snapshot host's envelope acknowledgement.
	return false, r.persistPage(state, event)
}

func (r *Runtime) persistPage(state *pb.RuntimeState, event *pb.RuntimeEvent) error {
	p := r.pages
	r.mu.Lock()
	previous := r.state
	r.mu.Unlock()
	q := &pb.StoreRequest{Operation: pb.StoreOperation_STORE_COMMIT, OwnerId: previous.OwnerId, Revocations: p.revoked}
	if h := p.history; h != nil {
		q.History, q.BeforeId, q.HasMore = true, h.BeforeId, h.HasMore
	}
	p.revoked = nil
	if event.Kind == pb.EventKind_SEND_FAILED {
		q.Failure = event
	}
	// Compare only control data, never historical message payloads.
	meta := func(s *pb.RuntimeState) *pb.RuntimeState {
		view := shallowState(s)
		view.Conversations = nil
		view.PendingSends = nil
		return view
	}
	chats := state.Conversations
	fast := p.editing(state)
	// commitEvent may dismiss a greeting. All other metadata is immutable
	// during a chat edit, so there is no need to traverse the address book.
	if p.Revision == 0 || len(state.Greetings) != len(previous.Greetings) || !fast && !proto.Equal(meta(previous), meta(state)) {
		q.Metadata = meta(state)
	}
	prior := make(map[conversationKey]*pb.ConversationState)
	queued := make(map[conversationKey]map[string]*pb.PendingSend)
	if previous.OwnerId == state.OwnerId {
		if fast {
			chats = make([]*pb.ConversationState, 0, len(p.edit.positions)+len(state.Conversations)-p.edit.base)
			for _, i := range p.edit.positions {
				chats = append(chats, state.Conversations[i])
			}
			chats = append(chats, state.Conversations[p.edit.base:]...)
		} else {
			for _, c := range previous.Conversations {
				prior[conversationKey{c.PeerId, c.GroupId}] = c
			}
		}
		for _, s := range previous.PendingSends {
			k := conversationKey{s.PeerId, s.GroupId}
			if queued[k] == nil {
				queued[k] = make(map[string]*pb.PendingSend)
			}
			queued[k][s.ClientMsgId] = s
		}
	}
	changed := make(map[conversationKey]bool)
	for _, v := range q.Revocations {
		changed[conversationKey{v.Chat.PeerId, v.Chat.GroupId}] = true
	}
	matched := make(map[conversationKey]map[string]bool)
	for _, c := range chats {
		k := conversationKey{c.PeerId, c.GroupId}
		old := prior[k]
		if fast {
			if i, exists := p.positions[k]; exists {
				old = previous.Conversations[i]
			}
		} else {
			delete(prior, k)
		}
		if changed[k] || len(c.Messages) > 0 || len(c.Blocks) > 0 || !proto.Equal(old, c) ||
			q.History && c.PeerId == p.history.Chat.PeerId && c.GroupId == p.history.Chat.GroupId {
			q.Changes = append(q.Changes, c)
		}
		for _, entry := range c.Messages {
			if entry.SenderId == state.OwnerId && entry.ClientMsgId != "" {
				if matched[k] == nil {
					matched[k] = map[string]bool{}
				}
				matched[k][entry.ClientMsgId] = true
			}
		}
	}
	for _, c := range prior {
		q.Removed = append(q.Removed, ref(c))
	}
	state.PendingSends = slices.DeleteFunc(state.PendingSends, func(s *pb.PendingSend) bool {
		return matched[conversationKey{s.PeerId, s.GroupId}][s.ClientMsgId]
	})
	for _, s := range state.PendingSends {
		k := conversationKey{s.PeerId, s.GroupId}
		if queued[k][s.ClientMsgId] == nil {
			if s.Content == nil {
				return errors.New("pending message has no content")
			}
			q.Queued = append(q.Queued, s)
		}
		delete(queued[k], s.ClientMsgId)
	}
	for _, set := range queued {
		for _, s := range set {
			q.Completed = append(q.Completed, s)
		}
	}
	if err := p.commit(q, state); err != nil {
		return err
	}
	for _, c := range chats {
		c.Messages = nil
		c.Blocks = nil
	}
	for i, s := range state.PendingSends {
		if s.Content != nil {
			state.PendingSends[i] = &pb.PendingSend{PeerId: s.PeerId, GroupId: s.GroupId, ClientMsgId: s.ClientMsgId, Kind: s.Kind}
		}
	}
	return nil
}

func (p *pageState) commit(q *pb.StoreRequest, state *pb.RuntimeState) error {
	p.tx++
	q.Epoch, q.BaseRevision, q.TxId = p.Epoch, p.Revision, p.tx
	res, err := p.Exchange(q)
	if err != nil {
		// A lost native acknowledgement may follow a successful transaction.
		// Reuse the same request identity and byte-for-byte contents.
		res, err = p.Exchange(q)
	}
	if err != nil {
		return fmt.Errorf("host storage: %w", err)
	}
	if res == nil || res.Rejected || res.Conflict || res.Revision != p.Revision+1 || len(res.Progress) != len(q.Changes) {
		return errors.New("host rejected message transaction")
	}
	for i, c := range q.Changes {
		a := res.Progress[i]
		if a.PeerId != c.PeerId || a.GroupId != c.GroupId || a.JoinedRevision != c.JoinedRevision || a.Cursor < c.Cursor {
			return errors.New("invalid storage progress")
		}
		c.Cursor = a.Cursor
		c.PendingStreamIds = a.PendingStreamIds
	}
	if resume := res.Restored; resume != nil {
		if q.Metadata == nil || q.OwnerId == state.OwnerId || resume.OwnerId != state.OwnerId || len(state.Conversations) != 0 || len(state.PendingSends) != 0 {
			return errors.New("unexpected restored account")
		}
		for _, c := range resume.Conversations {
			if len(c.Messages) != 0 || len(c.Blocks) != 0 {
				return errors.New("restored account contains bodies")
			}
		}
		state.Conversations, state.PendingSends = resume.Conversations, resume.PendingSends
	}
	p.Revision = res.Revision
	return nil
}

func (r *Runtime) saveHistory(state *pb.RuntimeState, req *msg.HistoryRequest, page *msg.PageResponse) error {
	key := conversationKey{req.PeerId, req.GroupId}
	if !key.valid() || page == nil || page.HasMore && len(page.Messages) == 0 || len(page.Messages) > 50 {
		return errors.New("invalid history page")
	}
	previous := req.BeforeMsgId
	for _, e := range page.Messages {
		if e.GetMsgId() <= 0 || previous > 0 && e.MsgId >= previous {
			return errors.New("invalid history order")
		}
		previous = e.MsgId
	}
	next := r.editChats(state, key)
	c := conversationFor(next, key)
	if req.GroupId != "" && c.JoinedRevision == 0 {
		return errors.New("group membership not established")
	}
	// Echoes may resolve an in-flight send even when discovered in history.
	// Use the normal publication path so the queue and its stubs agree.
	c.Messages = page.Messages
	r.pages.history = &pb.StoreRequest{Chat: ref(c), BeforeId: req.BeforeMsgId, HasMore: page.HasMore}
	defer func() { r.pages.history = nil }()
	return r.commit(next)
}

func (r *Runtime) notice(state *pb.RuntimeState, c *pb.ConversationState, event *pb.RuntimeEvent, after int64) (*pb.RuntimeEvent, error) {
	if !r.Paged() {
		return noticeFor(state, c, event, after), nil
	}
	page, err := r.pages.read(state.OwnerId, &pb.StoreRequest{Operation: pb.StoreOperation_STORE_NOTICE,
		Chat: ref(c), AfterId: after, MessageId: event.MessageId})
	if err != nil || len(page.Entries) == 0 {
		return nil, err
	}
	return noticeFor(state, &pb.ConversationState{Messages: page.Entries, OwnRead: c.OwnRead}, event, after), nil
}
