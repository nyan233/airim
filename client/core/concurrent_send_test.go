package core

import (
	"context"
	"fmt"
	"sync/atomic"
	"testing"
	"time"

	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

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
