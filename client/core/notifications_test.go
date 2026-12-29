package core

import (
	clientpb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/client/pb/message"
	"testing"
)

func TestRealtimeModeKeepsConnectionWhileResident(t *testing.T) {
	interrupts := 0
	r := &Runtime{ctx: t.Context(), active: true, interrupt: func() { interrupts++ }}
	r.SetRealtimeMode(clientpb.RealtimeMode_BACKGROUND)
	if interrupts != 0 || r.active || !r.background {
		t.Fatal("resident mode disconnected")
	}
	r.SetRealtimeMode(clientpb.RealtimeMode_FOREGROUND)
	if interrupts != 0 || !r.active || r.background {
		t.Fatal("resume disconnected")
	}
	r.SetRealtimeMode(clientpb.RealtimeMode_SUSPENDED)
	if interrupts != 1 || r.active || r.background {
		t.Fatal("suspension did not disconnect")
	}
}
func TestNoticeOnlyForNewUnreadIncoming(t *testing.T) {
	state := &clientpb.RuntimeState{OwnerId: 1}
	chat := &clientpb.ConversationState{
		Messages: []*messagepb.Entry{{MsgId: 1, SenderId: 2}, {MsgId: 2, SenderId: 2}, {MsgId: 3, SenderId: 1}, {MsgId: 4, SenderId: 2, RevokedAtMs: 3}, {MsgId: 5, SenderId: 2}, {MsgId: 6, SenderId: 2}},
		OwnRead:  &messagepb.ReadState{ReadThrough: 1, Extra: []*messagepb.ReadRange{{First: 5, Last: 5}}},
	}
	event := &clientpb.RuntimeEvent{MessageId: 5, PeerId: 2, EventId: "event"}
	n := noticeFor(state, chat, event, 1)
	if n.GetMessageId() != 2 || n.Kind != clientpb.EventKind_REALTIME_NOTICE || n.PeerId != 2 || n.EventId != "event" {
		t.Fatal(n)
	}
	if noticeFor(state, chat, event, 2) != nil {
		t.Fatal("replayed notice")
	}
}
