package message

import (
	"context"
	"fmt"
)

// Store one event per conversation. The consumer fans out to both private
// participants, or to the group's current members.
func (t conversationTarget) notifyMessage(hints *directHints, c *stream, msgID int64, event string) *directHint {
	h := directHint{msgID: msgID, kind: event}
	if event == "message.new" {
		h.excludeDeviceID = t.device
	}
	if t.group != "" {
		h.eventID = fmt.Sprintf("%s-m%d-%s", t.group, msgID, event)
		h.groupID = t.group
	} else {
		h.eventID = fmt.Sprintf("c%d-m%d-%s", c.id, msgID, event)
		h.userID, h.peerID, h.convID = t.owner, t.peer, c.id
	}
	*hints = append(*hints, h)
	return &(*hints)[len(*hints)-1]
}

func (s *Server) StartDelivery(ctx context.Context) {
	s.direct.register(ctx)
	go s.recoverPush(ctx)
}
