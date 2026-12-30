package core

import (
	"context"
	"slices"

	pb "github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

// A chat edit owns the listed headers and any appended chats. Existing
// headers cannot be deleted or reordered here. Account and directory
// operations that can change arbitrary fields still use operation.
type chatEdit struct {
	work      *pb.RuntimeState
	positions []int
	base      int
}

func (p *pageState) indexChats(state *pb.RuntimeState) {
	p.positions = make(map[conversationKey]int, len(state.Conversations))
	for i, c := range state.Conversations {
		p.positions[conversationKey{c.PeerId, c.GroupId}] = i
	}
}

// Only the slice containers and the edited protobufs need to be private.
// Published headers and other metadata are immutable. Each publication
// detaches the edited headers again: the same operation can commit many pages.
func (e *chatEdit) copy(s *pb.RuntimeState) *pb.RuntimeState {
	next := shallowState(s)
	next.Greetings = slices.Clone(s.Greetings)
	next.PendingSends = slices.Clone(s.PendingSends)
	next.Conversations = slices.Clone(s.Conversations)
	for _, i := range e.positions {
		next.Conversations[i] = proto.CloneOf(s.Conversations[i])
	}
	for i := e.base; i < len(s.Conversations); i++ {
		next.Conversations[i] = proto.CloneOf(s.Conversations[i])
	}
	return next
}

// Called under Runtime.op. A single-key edit avoids building a set.
func (r *Runtime) editChats(s *pb.RuntimeState, keys ...conversationKey) *pb.RuntimeState {
	if !r.Paged() {
		return proto.CloneOf(s)
	}
	e := &chatEdit{base: len(s.Conversations)}
	for _, key := range keys {
		if i, ok := r.pages.positions[key]; ok {
			e.positions = append(e.positions, i)
		}
	}
	if len(e.positions) > 1 {
		slices.Sort(e.positions)
		e.positions = slices.Compact(e.positions)
	}
	e.work = e.copy(s)
	r.pages.edit = e
	return e.work
}

func (r *Runtime) chatOperation(ctx context.Context, key conversationKey, fn func(context.Context, *pb.RuntimeState) error) error {
	return r.withPublishedState(ctx, func(ctx context.Context, s *pb.RuntimeState) error { return fn(ctx, r.editChats(s, key)) })
}

// Only the current operation's working copy can take the fast path.
func (p *pageState) editing(s *pb.RuntimeState) bool {
	return p != nil && p.edit != nil && p.edit.work == s
}

func (r *Runtime) publishLocked(state *pb.RuntimeState) {
	p := r.pages
	if !p.editing(state) {
		r.state = proto.CloneOf(state)
		if p != nil {
			p.indexChats(r.state)
		}
		return
	}
	first := len(r.state.Conversations)
	r.state = p.edit.copy(state)
	for i := first; i < len(r.state.Conversations); i++ {
		c := r.state.Conversations[i]
		p.positions[conversationKey{c.PeerId, c.GroupId}] = i
	}
}
