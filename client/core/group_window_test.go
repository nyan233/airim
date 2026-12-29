package core

import (
	client "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"testing"
)

func TestGroupRejoinDiscardsOldWindow(t *testing.T) {
	c := &client.ConversationState{GroupId: "g", JoinedRevision: 1, Messages: []*msg.Entry{{MsgId: 2}}, Cursor: 14}
	s := &client.RuntimeState{Conversations: []*client.ConversationState{c}, PendingSends: []*client.PendingSend{{GroupId: "g"}, {GroupId: "other"}}}
	summary := &msg.Conversation{GroupId: "g", JoinedRevision: 8, FirstVisibleMsgId: 21, JoinedAfterMsgId: 120, OwnRead: &msg.ReadState{ReadThrough: 120}}
	if !applyMembership(s, c, summary) || len(c.Messages) != 0 || c.Cursor != 20 || len(s.PendingSends) != 1 || s.PendingSends[0].GroupId != "other" {
		t.Fatal(s)
	}
	mergeEntries(c, &msg.Entry{MsgId: 1}, &msg.Entry{MsgId: 21})
	if len(c.Messages) != 1 || applyMembership(s, c, summary) {
		t.Fatal(c)
	}
}
