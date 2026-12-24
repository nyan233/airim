package core

import (
	"fmt"
	"slices"
	"testing"

	clientpb "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
)

func TestMergeEntriesFillsGapsAndKeepsRevocations(t *testing.T) {
	first, last := &msg.Entry{MsgId: 1}, &msg.Entry{MsgId: 5}
	second, replacement := &msg.Entry{MsgId: 2}, &msg.Entry{MsgId: 2, SenderId: 7}
	revoked := &msg.Entry{MsgId: 4, RevokedAtMs: 1}
	chat := &clientpb.ConversationState{
		Messages: []*msg.Entry{second, last},
		Blocks:   []*msg.Block{{MsgId: 4}, {MsgId: 5}},
	}
	mergeEntries(chat, first, replacement, nil, &msg.Entry{}, revoked, &msg.Entry{MsgId: 4})
	if !slices.Equal(chat.Messages, []*msg.Entry{first, replacement, revoked, last}) {
		t.Fatalf("unexpected message order or replacement: %v", chat.Messages)
	}
	if len(chat.Blocks) != 1 || chat.Blocks[0].MsgId != 5 {
		t.Fatalf("unexpected blocks after recall: %v", chat.Blocks)
	}
}

func TestRestoreUnorderedMessages(t *testing.T) {
	chat := &clientpb.ConversationState{PeerId: 5, Cursor: 1, Messages: []*msg.Entry{
		{MsgId: 3, RevokedAtMs: 42}, {MsgId: 1}, {MsgId: 3, Content: &msg.MessageContent{}},
	}}
	state := &clientpb.RuntimeState{GatewayEndpoint: "https://example.invalid", Conversations: []*clientpb.ConversationState{chat}}
	r, err := newRuntime(nil, &RuntimeOptions{Initial: state}, state.GatewayEndpoint)
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	got := r.cloneState().Conversations[0]
	if len(got.Messages) != 2 || got.Messages[0].MsgId != 1 || got.Messages[1].RevokedAtMs != 42 || got.Messages[1].Content != nil || got.Cursor != 1 {
		t.Fatalf("unexpected restored state: %v", got)
	}
	if len(chat.Messages) != 3 || chat.Messages[0].MsgId != 3 {
		t.Fatal("modified the host's snapshot")
	}
}

func BenchmarkMergeEntries(b *testing.B) {
	history := make([]*msg.Entry, 10_000)
	for i := range history {
		history[i] = &msg.Entry{MsgId: int64(i + 1)}
	}
	for _, size := range []int{1, 50} {
		b.Run(fmt.Sprintf("append%d", size), func(b *testing.B) {
			page := make([]*msg.Entry, size)
			for i := range page {
				page[i] = &msg.Entry{MsgId: int64(len(history) + i + 1)}
			}
			b.ReportAllocs()
			for b.Loop() {
				chat := &clientpb.ConversationState{Messages: slices.Clone(history)}
				mergeEntries(chat, page...)
			}
		})
	}
}
