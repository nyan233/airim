package core

import (
	"context"
	"errors"
	"io"
	"testing"

	msg "github.com/nyan233/airim/client/pb/message"
	mqtt "github.com/nyan233/airim/client/pb/mqtt"
	"google.golang.org/protobuf/proto"
)

func pushedText(id int64) *msg.Entry {
	return &msg.Entry{MsgId: id, SentAtMs: 1, SenderId: 7, Kind: msg.Kind_KIND_TEXT,
		Content: &msg.MessageContent{Body: &msg.MessageContent_Text{Text: &msg.TextContent{Text: "received"}}}}
}

func TestContentPushDurableProgressAndGap(t *testing.T) {
	store := &faultStore{Store: NewMemoryStore()}
	calls := 0
	invoke := func(_ context.Context, req proto.Message, route string) (proto.Message, error) {
		if route != "message/BatchSync" {
			t.Fatalf("unexpected %s", route)
		}
		calls++
		pos := req.(*msg.BatchSyncRequest).Positions[0]
		page := &msg.PageResponse{Cursor: 4}
		if !pos.ConfirmAfter || pos.PeerId != 7 {
			t.Fatalf("wrong gap request: %v", pos)
		}
		if calls == 1 && pos.After == 2 {
			page.Messages = []*msg.Entry{pushedText(3), pushedText(4)}
		} else if calls != 2 || pos.After != 4 {
			t.Fatalf("skipped a gap or refetched a delivered page: %v", pos)
		}
		return &msg.BatchSyncResponse{Pages: []*msg.PeerPage{{PeerId: 7, Page: page}}}, nil
	}
	r := testRuntime(t, store, invoke)
	state := r.Snapshot()
	state.Session, state.OwnerId = testSession(), 100
	if err := r.commit(state); err != nil {
		t.Fatal(err)
	}
	deliver := func(hint *msg.NotificationHint) error {
		data, err := proto.Marshal(hint)
		if err != nil {
			t.Fatal(err)
		}
		_, err = r.handleDecoded(t.Context(), "session", &mqtt.Notification{
			SchemaVersion: 1, EventType: "message.new", Payload: data,
		})
		return err
	}
	update := &msg.ConversationUpdate{PeerId: 7, ConversationId: 5, LastMsgId: 2, Entries: []*msg.Entry{pushedText(1), pushedText(2)}}
	private := &msg.NotificationHint{Updates: []*msg.ConversationUpdate{update}}
	group := &msg.NotificationHint{GroupId: "room", MsgId: 2, Entries: update.Entries}
	store.reject = true
	if err := deliver(private); !errors.Is(err, io.ErrShortWrite) || len(r.Snapshot().Conversations) != 0 {
		t.Fatal("published a push rejected by storage", err)
	}
	store.reject = false
	for _, hint := range []*msg.NotificationHint{private, group, private, group} {
		if err := deliver(hint); err != nil {
			t.Fatal(err)
		}
	}
	r.Close()
	r = testRuntime(t, store, invoke)
	resumed := r.Snapshot()
	if len(resumed.Conversations) != 2 || calls != 0 {
		t.Fatal("push unexpectedly read from the gateway", calls)
	}
	for _, chat := range resumed.Conversations {
		if chat.Cursor != 2 || chat.ConfirmedCursor != 0 || len(chat.Messages) != 2 {
			t.Fatal("wrong saved progress", chat)
		}
	}
	update.LastMsgId, update.Entries = 4, []*msg.Entry{pushedText(4)}
	if err := deliver(private); err != nil {
		t.Fatal(err)
	}
	chat := r.Snapshot().Conversations[0]
	if calls != 2 || chat.Cursor != 4 || chat.ConfirmedCursor != 4 || len(chat.Messages) != 4 {
		t.Fatal("missing gap recovery", chat, calls)
	}
}

func TestPushAndSendOutOfOrderKeepTombstone(t *testing.T) {
	r := testRuntime(t, NewMemoryStore(), nil)
	state := r.Snapshot()
	state.Session, state.OwnerId = testSession(), 100
	chat := conversationFor(state, conversationKey{peer: 7})
	own := pushedText(2)
	own.SenderId = 100
	mergeDelivered(chat, own)
	if chat.Cursor != 0 {
		t.Fatal("send confirmation skipped incoming message")
	}
	mergeEntries(chat, &msg.Entry{MsgId: 1, RevokedAtMs: 42, SenderId: 7})
	applyPushedEntries(state, chat, 1, []*msg.Entry{pushedText(1)})
	if chat.Cursor != 2 || chat.Messages[0].Content != nil || chat.Messages[0].RevokedAtMs != 42 {
		t.Fatal("stale push resurrected a revoked entry")
	}
	bad := pushedText(3)
	bad.Content = nil
	if applyPushedEntries(state, chat, 3, []*msg.Entry{bad}) || chat.Cursor != 2 {
		t.Fatal("incomplete content advanced the cursor")
	}
}
