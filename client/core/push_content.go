package core

import (
	clientpb "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

// A push and a Send response can arrive in either order. Advance only over
// locally present consecutive entries. Only a server sync page can skip IDs.
// The host accepts the entries and this cursor before any later confirmation.
func mergeDelivered(chat *clientpb.ConversationState, entries ...*msg.Entry) {
	if chat.RevocationSeq == nil && chat.Cursor == 0 && len(chat.Messages) == 0 {
		chat.RevocationSeq = proto.Int64(0)
	}
	mergeEntries(chat, entries...)
	i, _ := messageIndex(chat, chat.Cursor+1)
	for i < len(chat.Messages) && chat.Messages[i].MsgId == chat.Cursor+1 {
		chat.Cursor++
		i++
	}
}

// A malformed or legacy attachment falls back to syncing from the last
// committed cursor. Never treat a hint's last_msg_id as a delivered page.
func applyPushedEntries(state *clientpb.RuntimeState, chat *clientpb.ConversationState, last int64, entries []*msg.Entry) bool {
	if len(entries) == 0 || len(entries) > 500 || last <= chat.Cursor {
		return false
	}
	var previous int64
	start := 0
	for i, e := range entries {
		if e.GetMsgId() <= previous || e.MsgId > last || e.SenderId <= 0 || e.SentAtMs <= 0 ||
			(chat.PeerId != 0 && e.SenderId != chat.PeerId && e.SenderId != state.OwnerId) ||
			(e.ClientMsgId != "" && e.SenderId != state.OwnerId) {
			return false
		}
		if e.RevokedAtMs != 0 {
			if e.RevokedAtMs < 0 || e.Content != nil {
				return false
			}
		} else if e.Kind == msg.Kind_KIND_ENCRYPTED {
			envelopes := e.Content.GetEncrypted().GetEnvelopes()
			if chat.PeerId == 0 || e.Content != nil && (len(envelopes) != 1 || envelopes[0].GetDeviceId() != state.Session.GetDeviceId()) {
				return false
			}
		} else if e.Content.GetEncrypted() != nil || (e.Kind != msg.Kind_KIND_MULTI_BLOCK && e.Content.GetBody() == nil) {
			return false
		}
		previous = e.MsgId
		if e.MsgId <= chat.Cursor {
			start = i + 1
		}
	}
	if start == len(entries) {
		return false
	}
	mergeDelivered(chat, entries[start:]...)
	return true
}
