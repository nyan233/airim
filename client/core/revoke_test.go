package core

import (
	"context"
	"errors"
	clientpb "github.com/nyan233/airim/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
	"testing"
)

func TestRevokePersistsPlaceholderThroughInvoke(t *testing.T) {
	for _, key := range []conversationKey{{peer: 5}, {group: "group"}} {
		t.Run(key.group, func(t *testing.T) {
			store := NewMemoryStore()
			r := testRuntime(t, store, func(_ context.Context, request proto.Message, route string) (proto.Message, error) {
				if route != "message/Revoke" {
					t.Fatalf("route %s", route)
				}
				req := request.(*messagepb.MessageRequest)
				if req.SessionToken != "session" || req.PeerId != key.peer || req.GroupId != key.group {
					t.Fatalf("request %v", req)
				}
				return &messagepb.MessageResponse{Message: &messagepb.Entry{MsgId: 1, SenderId: 100, RevokedAtMs: 123}}, nil
			})
			state := r.Snapshot()
			state.Session = testSession()
			mergeEntries(conversationFor(state, key), &messagepb.Entry{MsgId: 1, Content: &messagepb.MessageContent{Body: &messagepb.MessageContent_Text{Text: &messagepb.TextContent{Text: "secret"}}}})
			if err := r.commit(state); err != nil {
				t.Fatal(err)
			}
			req := &messagepb.MessageRequest{PeerId: key.peer, GroupId: key.group, MsgId: 1}
			for i := 0; i < 2; i++ {
				if _, err := r.Invoke(t.Context(), req, "message/Revoke"); err != nil {
					t.Fatal(err)
				}
			}
			if req.SessionToken != "" {
				t.Fatal("mutated caller request")
			}
			data, _ := store.Load()
			restored := new(clientpb.RuntimeState)
			if err := proto.Unmarshal(data, restored); err != nil {
				t.Fatal(err)
			}
			entries := conversationFor(restored, key).Messages
			if len(entries) != 1 || entries[0].Content != nil || entries[0].RevokedAtMs == 0 {
				t.Fatalf("cache %v", entries)
			}
			mergeEntries(conversationFor(restored, key), &messagepb.Entry{MsgId: 1, Content: &messagepb.MessageContent{}})
			if conversationFor(restored, key).Messages[0].RevokedAtMs == 0 {
				t.Fatal("stale response resurrected message")
			}
		})
	}
}

func TestRevokeFailureLeavesCacheUnchanged(t *testing.T) {
	denied := errors.New("revocation rejected")
	r := testRuntime(t, NewMemoryStore(), func(context.Context, proto.Message, string) (proto.Message, error) { return nil, denied })
	state := r.Snapshot()
	state.Session = testSession()
	conversationFor(state, conversationKey{peer: 5}).Messages = []*messagepb.Entry{{MsgId: 1, Content: &messagepb.MessageContent{}}}
	if err := r.commit(state); err != nil {
		t.Fatal(err)
	}
	if _, err := r.RevokeMessage(t.Context(), &messagepb.MessageRequest{PeerId: 5, MsgId: 1}); !errors.Is(err, denied) {
		t.Fatal(err)
	}
	if !proto.Equal(state, r.Snapshot()) {
		t.Fatal("failed revoke changed state")
	}
}

func TestOfflineRevocationAndDuplicateNotification(t *testing.T) {
	calls := 0
	r := testRuntime(t, NewMemoryStore(), func(_ context.Context, request proto.Message, route string) (proto.Message, error) {
		switch route {
		case "message/Sync":
			return &messagepb.PageResponse{}, nil
		case "message/CheckStatus":
			calls++
			return &messagepb.StatusResponse{Messages: []*messagepb.EntryStatus{{MsgId: 1, RevokedAtMs: 200}}}, nil
		default:
			t.Fatalf("route %s", route)
			return nil, nil
		}
	})
	state := r.Snapshot()
	state.Session = testSession()
	chat := conversationFor(state, conversationKey{peer: 5})
	chat.Cursor = 1
	chat.ConfirmedCursor = 1
	chat.Messages = []*messagepb.Entry{{MsgId: 1, SentAtMs: 1, Content: &messagepb.MessageContent{}}}
	if err := r.commit(state); err != nil {
		t.Fatal(err)
	}
	// Even a very old cached message must be checked after time spent offline.
	if err := r.operation(t.Context(), func(ctx context.Context, s *clientpb.RuntimeState) error {
		return r.checkRevocations(ctx, s, "session", conversationKey{peer: 5}, s.Conversations[0].Messages)
	}); err != nil {
		t.Fatal(err)
	}
	hint, _ := proto.Marshal(&messagepb.NotificationHint{PeerId: 5, MsgId: 1})
	data, _ := proto.Marshal(&mqttpb.Notification{SchemaVersion: 1, EventType: "message.revoked", Payload: hint})
	for i := 0; i < 2; i++ {
		event, err := r.handleNotification(t.Context(), "session", data)
		if err != nil || event.GetMessage().GetRevokedAtMs() == 0 {
			t.Fatalf("event %v: %v", event, err)
		}
	}
	if calls != 1 || r.Snapshot().Conversations[0].Messages[0].Content != nil {
		t.Fatal("revocation was lost or redundantly checked")
	}
}
