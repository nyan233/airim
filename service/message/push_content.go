package message

import (
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

// Leave room for the notification envelope under MQTT's 64 KiB limit.
const pushContentLimit = 60 << 10

// Only the new topics carry content. Previously queued references remain
// useful as sync hints, but must never supply unvalidated device payloads.
func validQueuedEntry(entries []*pb.Entry, id int64) bool {
	if len(entries) != 1 {
		return false
	}
	e := entries[0]
	if e.GetMsgId() != id || e.GetSenderId() <= 0 || e.SentAtMs <= 0 || e.RevokedAtMs != 0 {
		return false
	}
	if e.Kind == pb.Kind_KIND_MULTI_BLOCK {
		return e.Content == nil
	}
	return e.Content.GetBody() != nil && (e.Kind == pb.Kind_KIND_ENCRYPTED) == (e.Content.GetEncrypted() != nil)
}

// Never modify the shared MQ entry. Send and each MQTT destination see
// only their own envelope and the sender's own client message ID.
func entryForDevice(row *pb.Entry, viewer int64, device string) *pb.Entry {
	e := &pb.Entry{
		MsgId: row.MsgId, SenderId: row.SenderId, Kind: row.Kind, SentAtMs: row.SentAtMs,
		Content: contentForDevice(row.Content, device), RevokedAtMs: row.RevokedAtMs, LastBlockId: row.LastBlockId,
	}
	if row.SenderId == viewer {
		e.ClientMsgId = row.ClientMsgId
	}
	return e
}

// Ordered MQ batches contain at most one event per conversation. The
// base notification has already removed this device's outgoing updates.
func (g *pushGroup) prepare() func(string, *mqtt.Notification) *mqtt.Notification {
	entries := make(map[int64]*pb.Entry)
	for _, u := range g.updates {
		if u.entry != nil {
			entries[u.update.ConversationId] = u.entry
		}
	}
	if len(entries) == 0 {
		return nil
	}
	return func(device string, base *mqtt.Notification) *mqtt.Notification {
		h := new(pb.NotificationHint)
		if proto.Unmarshal(base.Payload, h) != nil {
			return base
		}
		for _, u := range h.Updates {
			if e := entries[u.ConversationId]; e != nil && e.MsgId == u.LastMsgId {
				u.Entries = []*pb.Entry{entryForDevice(e, g.user, device)}
			}
		}
		return withContent(base, h)
	}
}

func withContent(base *mqtt.Notification, h *pb.NotificationHint) *mqtt.Notification {
	if proto.Size(h) > pushContentLimit {
		return base
	}
	data, err := proto.Marshal(h)
	if err != nil {
		return base
	}
	n := proto.CloneOf(base)
	n.Payload = data
	return n
}
