package message

import (
	"context"
	"errors"
	"time"

	db "github.com/nyan233/airim/infra/database"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	pushpb "github.com/nyan233/airim/service/syspush/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

// Keep each source offset separate even when MQTT coalesces its watermarks.
type remoteMessage struct {
	input                                int
	source, group, senderName, groupName string
	conversation                         int64
	entry                                *pb.Entry
}

type offlineDevice struct {
	joinedAfter int64
	message     *remoteMessage
	candidate   *userpb.PushCandidate
	binding     string
}

type offlineBatch struct {
	devices []offlineDevice
	failed  map[int]error
}

func (b *offlineBatch) add(m *remoteMessage, user int64, device string) {
	b.addAfter(m, user, device, 0)
}
func (b *offlineBatch) addAfter(m *remoteMessage, user int64, device string, head int64) {
	e := m.entry
	if e == nil || head > 0 && e.MsgId <= head || e.SenderId == user || e.SentAtMs+push.Lifetime.Milliseconds() <= time.Now().UnixMilli() {
		return
	}
	if e.Kind == pb.Kind_KIND_ENCRYPTED {
		selected := false
		for _, env := range e.Content.GetEncrypted().GetEnvelopes() {
			if env.GetDeviceId() == device && len(env.GetCiphertext()) > 0 {
				selected = true
				break
			}
		}
		if !selected {
			return
		}
	}
	c := &userpb.PushCandidate{UserId: user, DeviceId: device, PeerId: e.SenderId, GroupId: m.group, CreatedAtMs: e.SentAtMs}
	b.devices = append(b.devices, offlineDevice{message: m, candidate: c, joinedAfter: head})
}

func (b *offlineBatch) fail(m *remoteMessage, err error) {
	if b.failed == nil {
		b.failed = make(map[int]error)
	}
	b.failed[m.input] = err
}

func (s *Server) fallback(ctx context.Context, b *offlineBatch) {
	eligible := make(map[*remoteMessage][]offlineDevice)
	for len(b.devices) > 0 {
		n := min(len(b.devices), 100)
		page := b.devices[:n]
		b.devices = b.devices[n:]
		req := new(userpb.PushTargetsRequest)
		for _, d := range page {
			req.Candidates = append(req.Candidates, d.candidate)
		}
		policy, err := s.users.BatchPushTargets(ctx, req)
		if err == nil && len(policy.GetTargets()) != n {
			err = errors.New("incomplete chat push policy")
		}
		for i, d := range page {
			if err != nil {
				b.fail(d.message, err)
				continue
			}
			d.binding = policy.Targets[i].GetBindingRef()
			if d.binding != "" {
				eligible[d.message] = append(eligible[d.message], d)
			}
		}
	}
	var events []*mqpb.Message
	var sources []*remoteMessage
	flush := func() {
		if len(events) == 0 {
			return
		}
		attempt, cancel := context.WithTimeout(ctx, 5*time.Second)
		defer cancel()
		resp, err := s.direct.bus.PublishBatch(attempt, &mqpb.PublishBatchRequest{Messages: events})
		if err == nil && len(resp.GetResults()) != len(events) {
			err = errors.New("incomplete push receipts")
		}
		for i, m := range sources {
			if err != nil {
				b.fail(m, err)
				continue
			}
			if !confirmedPreview(resp.Results[i]) {
				b.fail(m, errors.New("unconfirmed chat push"))
			}
		}
		events = nil
		sources = nil
	}
	for m, devices := range eligible {
		counts, err := s.unreadForPush(ctx, m, devices)
		if err != nil {
			b.fail(m, err)
			continue
		}
		for _, d := range devices {
			uid := d.candidate.UserId
			if counts[uid] == 0 {
				continue
			}
			title, body := m.preview(counts[uid])
			ref := push.ConversationRef(uid, d.candidate.DeviceId, m.entry.SenderId, m.group)
			event, err := push.NewEvent(push.Chat, m.source, m.entry.SentAtMs, &pushpb.Push{BindingRef: d.binding, Title: title, Body: body, ConversationRef: ref})
			if err != nil {
				b.fail(m, err)
				continue
			}
			events = append(events, event)
			sources = append(sources, m)
			if len(events) == 100 {
				flush()
			}
		}
	}
	flush()
}

// A read on another device can change the count between attempts. An
// already committed location for this exact source + binding wins. An
// in-flight conflict has no location and must not be acknowledged.
func confirmedPreview(r *mqpb.PublishResponse) bool {
	if r.GetLocation().GetTopic() != push.Topic {
		return false
	}
	if r.RPCError() == nil {
		return true
	}
	return r.GetDuplicate() && r.GetStatus().GetSource() == "mq" && r.Status.Code == int32(mqpb.ErrorCode_MQ_VERSION_CONFLICT)
}

func isRead(state *pb.ReadState, id int64) bool {
	if id <= state.GetReadThrough() {
		return true
	}
	for _, r := range state.GetExtra() {
		if id < r.First {
			break
		}
		if id <= r.Last {
			return true
		}
	}
	return false
}

func (s *Server) unreadForPush(ctx context.Context, m *remoteMessage, devices []offlineDevice) (map[int64]int64, error) {
	var counts map[int64]int64
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		counts = make(map[int64]int64)
		conversation := m.conversation
		if m.group != "" {
			c, err := (conversationTarget{group: m.group}).find(ctx, tx)
			if err != nil || c == nil {
				return err
			}
			conversation = c.id
		}
		byKey := make(map[string]int64)
		states := make(map[int64]*pb.ReadState)
		for _, d := range devices {
			uid := d.candidate.UserId
			byKey[key(conversation, uid)] = uid
			states[uid] = new(pb.ReadState)
		}
		reads, err := selectByKeys[model.Read](ctx, tx, "record_key", byKey)
		if err != nil {
			return err
		}
		for _, r := range reads {
			if err := proto.Unmarshal(r.State, states[byKey[r.Key]]); err != nil {
				return err
			}
		}
		// Account read rows can be absent before the new member opens the chat.
		for _, d := range devices {
			state := states[d.candidate.UserId]
			state.ReadThrough = max(state.ReadThrough, d.joinedAfter)
		}
		// Read the sharded sequence once per page, never loading any message
		// bodies. A newer event has its own ordered callback and snapshot.
		end := m.entry.MsgId
		cursor := end
		for uid, state := range states {
			if isRead(state, end) {
				delete(states, uid)
				continue
			}
			cursor = min(cursor, state.ReadThrough)
		}
		size := uint32(1024)
		found := false
		for cursor < end {
			var rows []model.Meta
			err := tx.Select(ctx, &rows, db.Query{Columns: []string{"msg_id", "sender_id", "revoked_at_ms"},
				Where: []db.Where{eq("conversation_id", conversation), rangeWhere("msg_id", db.Greater, cursor), rangeWhere("msg_id", db.LessOrEqual, end)},
				Limit: &size, Order: []db.Order{{Column: "msg_id"}}})
			if err != nil {
				return err
			}
			if len(rows) == 0 {
				break
			}
			for _, row := range rows {
				cursor = row.MsgId
				if row.RevokedAtMs != 0 {
					continue
				}
				if row.MsgId == end {
					found = row.SenderId == m.entry.SenderId
				}
				for uid, state := range states {
					if row.SenderId != uid && !isRead(state, row.MsgId) {
						counts[uid]++
					}
				}
			}
		}
		if !found {
			counts = nil
		}
		return nil
	})
	return counts, err
}
