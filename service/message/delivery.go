package message

import (
	"context"
	"fmt"
)

func (t conversationTarget) notifyMessage(hints *directHints, c *stream, msgID int64, event string) {
	if t.group != "" {
		h := directHint{eventID: fmt.Sprintf("%s-m%d-%s", t.group, msgID, event), groupID: t.group, msgID: msgID, kind: event}
		if event == "message.new" {
			h.excludeDeviceID = t.device
		}
		*hints = append(*hints, h)
		return
	}
	prefix := fmt.Sprintf("c%d-m%d-%s", c.id, msgID, event)
	low, high := min(t.owner, t.peer), max(t.owner, t.peer)
	add := func(suffix string, userID, peerID int64) {
		h := directHint{eventID: prefix + suffix, userID: userID, peerID: peerID, convID: c.id, msgID: msgID, kind: event}
		if event == "message.new" && userID == t.owner {
			// Send returns the committed entry to this device. Other sessions
			// of the sender still need the same sync hint as before.
			h.excludeDeviceID = t.device
		}
		*hints = append(*hints, h)
	}
	add("-low", low, high)
	add("-high", high, low)
}

func (s *Server) StartDelivery(ctx context.Context) {
	s.direct.register(ctx)
	go s.recoverPush(ctx)
	go s.scanStreams(ctx)
	go s.publishBotEvents(ctx)
}
