package core

import (
	"context"
	"testing"

	clientpb "github.com/nyan233/airim/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestBlockHintRecoversGapAndSurvivesRestart(t *testing.T) {
	store := NewMemoryStore()
	calls := 0
	invoker := func(_ context.Context, in proto.Message, route string) (proto.Message, error) {
		if route != "message/ListBlocks" {
			t.Fatalf("unexpected request %s", route)
		}
		req := in.(*msg.ListBlocksRequest)
		if req.Limit > 50 || req.PeerId != 2 || req.MsgId != 1 || req.SessionToken != "session" {
			t.Fatalf("bad request %v", req)
		}
		calls++
		switch calls {
		case 1:
			if req.AfterBlockId != nil {
				t.Fatal("must include block zero")
			}
			return &msg.BlocksResponse{Blocks: []*msg.Block{{Type: "content", MsgId: 1, Kind: msg.Kind_KIND_TEXT, Content: &msg.MessageContent{Body: &msg.MessageContent_Text{Text: &msg.TextContent{Text: "hello"}}}}}, HasMore: true, LastBlockId: 1}, nil
		case 2:
			if req.AfterBlockId == nil || *req.AfterBlockId != 0 {
				t.Fatal("expected explicit cursor 0")
			}
			return &msg.BlocksResponse{Blocks: []*msg.Block{{Type: "end", MsgId: 1, BlockId: 1}}, LastBlockId: 1}, nil
		}
		t.Fatal("retrieved duplicate page")
		return nil, nil
	}
	r := testRuntime(t, store, invoker)
	state := r.cloneState()
	state.Session = testSession()
	state.OwnerId = 100
	chat := conversationFor(state, conversationKey{peer: 2})
	chat.Cursor = 1
	chat.ConfirmedCursor = 1
	chat.Messages = []*msg.Entry{{MsgId: 1, SenderId: 2, Kind: msg.Kind_KIND_MULTI_BLOCK}}
	if err := r.commit(state); err != nil {
		t.Fatal(err)
	}
	hint := func(n int64) []byte {
		payload, _ := proto.Marshal(&msg.NotificationHint{PeerId: 2, MsgId: 1, BlockId: proto.Int64(n)})
		raw, _ := proto.Marshal(&mqttpb.Notification{EventType: "message.block.written", SchemaVersion: 1, Payload: payload})
		return raw
	}
	e, err := r.handleNotification(t.Context(), "session", hint(1))
	if err != nil || e.Kind != clientpb.EventKind_MESSAGE_BLOCK_WRITTEN || len(e.Blocks) != 2 || e.Blocks[1].Type != "end" {
		t.Fatalf("missing end: %v %v", e, err)
	}
	if err = r.Close(); err != nil {
		t.Fatal(err)
	}
	r = testRuntime(t, store, invoker)
	if e, err = r.handleNotification(t.Context(), "session", hint(0)); err != nil || e.Message != nil {
		t.Fatalf("late hint replayed: %v %v", e, err)
	}
	chat = r.Snapshot().Conversations[0]
	if len(chat.Blocks) != 2 || len(chat.Messages) != 1 || chat.Cursor != 1 {
		t.Fatal("lost persisted stream or advanced conversation")
	}
	mergeEntries(chat, &msg.Entry{MsgId: 1, SenderId: 2, RevokedAtMs: 5})
	if len(chat.Blocks) != 0 {
		t.Fatal("revoked content retained")
	}
}
