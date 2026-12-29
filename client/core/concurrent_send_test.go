package core

import (
	"context"
	"fmt"
	"sync/atomic"
	"testing"
	"time"

	client "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

func TestRejoinWhileSendIsInFlight(t *testing.T) {
	started, release := make(chan struct{}), make(chan struct{})
	r := avatarRuntime(t, NewMemoryStore(), func(ctx context.Context, in proto.Message, route string) (proto.Message, error) {
		switch route {
		case "message/Send":
			close(started)
			select {
			case <-release:
			case <-ctx.Done():
				return nil, ctx.Err()
			}
			return &msg.MessageResponse{Message: &msg.Entry{MsgId: 1, ClientMsgId: in.(*msg.SendRequest).ClientMsgId, SenderId: 100}}, nil
		case "message/ListConversations":
			return &msg.ListResponse{}, nil
		case "message/ListGroupConversations":
			return &msg.ListGroupConversationsResponse{Conversations: []*msg.Conversation{
				{GroupId: "room", JoinedRevision: 2, FirstVisibleMsgId: 1, OwnRead: &msg.ReadState{}},
			}}, nil
		default:
			return nil, fmt.Errorf("unexpected %s", route)
		}
	})
	state := r.Snapshot()
	state.Conversations = []*client.ConversationState{{GroupId: "room", JoinedRevision: 1}}
	if err := r.commit(state); err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 4*time.Second)
	defer cancel()
	done := make(chan error, 1)
	go func() { done <- r.SendGroup(ctx, "room", "previous window") }()
	select {
	case <-started:
	case <-ctx.Done():
		t.Fatal(ctx.Err())
	}
	if err := r.Sync(ctx); err != nil {
		t.Fatal(err)
	}
	close(release)
	if err := <-done; err != context.Canceled {
		t.Fatalf("stale ack: %v", err)
	}
	state = r.Snapshot()
	if len(state.PendingSends) != 0 || len(state.Conversations) != 1 || state.Conversations[0].JoinedRevision != 2 || len(state.Conversations[0].Messages) != 0 {
		t.Fatal("late response recreated a removed message")
	}
}

// Delay the first response after assigning a sequence, then run reconnect and
// another submit. Neither may duplicate the first request or overwrite the second.
func TestSendAndSyncDuringDelayedConfirmation(t *testing.T) {
	first, release := make(chan struct{}), make(chan struct{})
	var count atomic.Int32
	r := avatarRuntime(t, NewMemoryStore(), func(ctx context.Context, in proto.Message, route string) (proto.Message, error) {
		switch route {
		case "message/Send":
			b := in.(*msg.SendRequest)
			id := count.Add(1)
			if id == 1 {
				close(first)
				select {
				case <-release:
				case <-ctx.Done():
					return nil, ctx.Err()
				}
			}
			return &msg.MessageResponse{Message: &msg.Entry{SenderId: 100, MsgId: int64(id), ClientMsgId: b.ClientMsgId, Kind: b.Kind, Content: b.Content}}, nil
		case "message/ListConversations":
			return &msg.ListResponse{}, nil
		case "message/ListGroupConversations":
			return &msg.ListGroupConversationsResponse{}, nil
		default:
			return nil, fmt.Errorf("unexpected %s", route)
		}
	})
	ctx, cancel := context.WithTimeout(t.Context(), 4*time.Second)
	defer cancel()
	done := make(chan error, 1)
	go func() { done <- r.Send(ctx, 8, "first") }()
	select {
	case <-first:
	case <-ctx.Done():
		t.Fatal(ctx.Err())
	}
	if err := r.Sync(ctx); err != nil {
		t.Fatal(err)
	}
	if err := r.Send(ctx, 8, "second"); err != nil {
		t.Fatal(err)
	}
	snap := r.Snapshot()
	if count.Load() != 2 || len(snap.PendingSends) != 1 || snap.Conversations[0].Cursor != 0 {
		t.Fatal("replayed a live send or advanced over the gap")
	}
	close(release)
	if err := <-done; err != nil {
		t.Fatal(err)
	}
	snap = r.Snapshot()
	c := snap.Conversations[0]
	if len(snap.PendingSends) != 0 || c.Cursor != 2 || len(c.Messages) != 2 || c.Messages[1].Content.GetText().Text != "second" {
		t.Fatal("late confirmation lost a concurrent commit")
	}
}

func TestSendWhileHistoryPageIsDelayed(t *testing.T) {
	fetching, release := make(chan struct{}), make(chan struct{})
	r := avatarRuntime(t, NewMemoryStore(), func(ctx context.Context, in proto.Message, route string) (proto.Message, error) {
		switch route {
		case "message/ListConversations":
			return &msg.ListResponse{Conversations: []*msg.Conversation{{PeerId: 8, LatestMsgId: 1, LatestRevocationSeq: proto.Int64(0)}}}, nil
		case "message/ListGroupConversations":
			return &msg.ListGroupConversationsResponse{}, nil
		case "message/Sync":
			after := in.(*msg.SyncRequest).GetAfter()
			if after != 0 {
				return &msg.PageResponse{Cursor: after}, nil
			}
			close(fetching)
			select {
			case <-release:
			case <-ctx.Done():
				return nil, ctx.Err()
			}
			return &msg.PageResponse{Cursor: 1, Messages: []*msg.Entry{{SenderId: 8, MsgId: 1}}}, nil
		case "message/ConfirmSync":
			return &msg.CursorResponse{SyncedThrough: in.(*msg.ConfirmSyncRequest).SyncedThrough}, nil
		case "message/GetReadState":
			return &msg.ReadResponse{}, nil
		case "message/Send":
			p := in.(*msg.SendRequest)
			return &msg.MessageResponse{Message: &msg.Entry{SenderId: 100, MsgId: 2, ClientMsgId: p.ClientMsgId, Content: p.Content, Kind: p.Kind}}, nil
		default:
			return nil, fmt.Errorf("unexpected route %s", route)
		}
	})
	ctx, cancel := context.WithTimeout(t.Context(), 4*time.Second)
	defer cancel()
	done := make(chan error, 1)
	go func() { done <- r.Sync(ctx) }()
	select {
	case <-fetching:
	case <-ctx.Done():
		t.Fatal(ctx.Err())
	}
	if err := r.Send(ctx, 8, "local"); err != nil {
		t.Fatal(err)
	}
	close(release)
	if err := <-done; err != nil {
		t.Fatal(err)
	}
	chat := r.Snapshot().Conversations[0]
	rows := chat.Messages
	if chat.Cursor != 2 || chat.ConfirmedCursor != 2 || len(rows) != 2 || rows[0].MsgId != 1 || rows[1].Content.GetText().Text != "local" {
		t.Fatal("stale page overwrote concurrent send")
	}
}
