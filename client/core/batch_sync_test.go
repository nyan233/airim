package core

import (
	"context"
	"errors"
	"io"
	"testing"

	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestMergedHintBatchSyncDurableCursors(t *testing.T) {
	store := &faultStore{Store: NewMemoryStore()}
	var calls, confirm int
	r := testRuntime(t, store, func(ctx context.Context, request proto.Message, route string) (proto.Message, error) {
		if route == "user/Login" {
			return testSession(), nil
		}
		if route != "message/BatchSync" {
			t.Fatalf("not batched: %s", route)
		}
		calls++
		q := request.(*msg.BatchSyncRequest)
		res := new(msg.BatchSyncResponse)
		for _, p := range q.Positions {
			page := &msg.PageResponse{Cursor: p.After}
			if p.ConfirmAfter {
				if store.reject || p.After == 0 {
					t.Fatal("premature confirmation")
				}
				confirm++
			}
			if p.After == 0 {
				if len(q.Positions) != 2 {
					t.Fatal("peers were not batched")
				}
				page.Messages = []*msg.Entry{{MsgId: 1, SenderId: p.PeerId}}
				page.Cursor = 1
				page.HasMore = p.PeerId == 7
			} else if p.PeerId == 7 && p.After == 1 {
				page.Messages = []*msg.Entry{{MsgId: 2, SenderId: 7}, {MsgId: 3, SenderId: 7}}
				page.Cursor = 3
			}
			res.Pages = append(res.Pages, &msg.PeerPage{PeerId: p.PeerId, Page: page})
		}
		return res, nil
	})
	if err := r.Login(t.Context(), "me", "pw"); err != nil {
		t.Fatal(err)
	}
	raw, _ := proto.Marshal(&msg.NotificationHint{PeerId: 7, MsgId: 3, Updates: []*msg.ConversationUpdate{
		{ConversationId: 42, PeerId: 7, LastMsgId: 3}, {ConversationId: 43, PeerId: 8, LastMsgId: 1},
	}})
	data, _ := proto.Marshal(&mqtt.Notification{SchemaVersion: 1, EventId: "merged", EventType: "message.new", Payload: raw})
	store.reject = true
	if _, err := r.handleNotification(t.Context(), "session", data); !errors.Is(err, io.ErrShortWrite) || len(r.Snapshot().Conversations) != 0 || confirm != 0 {
		t.Fatal("failed save advanced cursors", err)
	}
	store.reject = false
	event, err := r.handleNotification(t.Context(), "session", data)
	if err != nil || event.GetPeerId() != 8 || event.GetMessageId() != 1 || confirm != 3 || calls != 4 {
		t.Fatal(event, err, confirm, calls)
	}
	chats := r.Snapshot().Conversations
	if len(chats) != 2 || chats[0].Cursor != 3 || chats[0].ConfirmedCursor != 3 || len(chats[0].Messages) != 3 || chats[1].ConfirmedCursor != 1 {
		t.Fatal(chats)
	}
	if again, err := r.handleNotification(t.Context(), "session", data); err != nil || again != nil || calls != 4 {
		t.Fatal("replayed update fetched twice", again, err)
	}
}
