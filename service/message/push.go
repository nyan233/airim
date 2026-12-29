package message

import (
	"context"
	"crypto/sha256"
	"fmt"
	"strconv"

	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	user "github.com/nyan233/airim/service/user/client"
	"google.golang.org/protobuf/proto"
)

type pushGroup struct {
	user     int64
	id, kind string
	hint     *pb.NotificationHint
	updates  []pushUpdate
	inputs   []int
}

type pushUpdate struct {
	id, excludeDeviceID string
	update              *pb.ConversationUpdate
	entry               *pb.Entry
	remote              *remoteMessage
}

// Only message.new represents a monotonic sync watermark. A revocation,
// receipt or block must keep its own identity, even for the same conversation.
func groupPush(req *mqpb.DeliveryBatchRequest) ([]*pushGroup, error) {
	if len(req.GetItems()) == 0 || len(req.Items) > pushBatchSize {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid push batch size")
	}
	users := map[int64]*pushGroup{}
	peers := map[[2]int64]int64{}
	var groups []*pushGroup
	add := func(i int, userID, peerID int64, m *mqpb.Message, u *pb.ConversationUpdate, entry *pb.Entry, exclude, senderName string) error {
		key := [2]int64{userID, u.ConversationId}
		if peer := peers[key]; peer != 0 && peer != peerID {
			return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "inconsistent conversation peers")
		}
		peers[key] = peerID
		g := users[userID]
		if g == nil {
			g = &pushGroup{user: userID, kind: m.EventType}
			users[userID] = g
			groups = append(groups, g)
		}
		g.inputs = append(g.inputs, i)
		// Never reuse the raw update as an MQTT hint: it can contain all envelopes.
		g.updates = append(g.updates, pushUpdate{
			id: m.EventId, excludeDeviceID: exclude, entry: entry,
			update: &pb.ConversationUpdate{ConversationId: u.ConversationId, PeerId: peerID, LastMsgId: u.LastMsgId},
		})
		if entry != nil && entry.SenderId != userID && push.Enabled() {
			g.updates[len(g.updates)-1].remote = &remoteMessage{input: i, source: m.EventId, conversation: u.ConversationId, entry: entry, senderName: senderName}
		}
		return nil
	}
	for i, item := range req.Items {
		m := item.GetMessage()
		uid, err := strconv.ParseInt(m.GetPartitionKey(), 10, 64)
		h := new(pb.NotificationHint)
		current := m.GetTopic() == pushTopic && m.GetSchemaVersion() == 2
		legacy := (m.GetTopic() == recipientPushTopic || m.GetTopic() == legacyPushTopic) && m.GetSchemaVersion() == 1
		if err != nil || uid <= 0 || (!current && !legacy) || m.EventId == "" ||
			item.Partition != req.Items[0].Partition || proto.Unmarshal(m.Payload, h) != nil || h.PeerId <= 0 || h.GroupId != "" ||
			len(h.Entries) != 0 || (m.EventType != "message.new" && len(h.Updates) != 0) ||
			(current && (uid == h.PeerId || m.Hash != privateHash(uid, h.PeerId))) {
			return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid private push event")
		}
		switch m.EventType {
		case "message.new":
			if len(h.Updates) != 1 || h.Updates[0].GetConversationId() <= 0 || h.Updates[0].PeerId != h.PeerId || h.Updates[0].LastMsgId != h.MsgId || h.MsgId <= 0 {
				return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid conversation update")
			}
			u := h.Updates[0]
			var entry *pb.Entry
			if current {
				if !validQueuedEntry(u.Entries, h.MsgId) || u.Entries[0].SenderId != uid {
					return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid private message content")
				}
				entry = u.Entries[0]
				if err := add(i, h.PeerId, uid, m, u, entry, "", h.PushSenderName); err != nil {
					return nil, err
				}
			} else if len(u.Entries) != 0 {
				return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "unexpected content in legacy event")
			}
			if err := add(i, uid, h.PeerId, m, u, entry, h.ExcludeDeviceId, h.PushSenderName); err != nil {
				return nil, err
			}
		case "message.read", "message.peer_read", "message.revoked", blockWritten:
			h.ExcludeDeviceId = ""
			groups = append(groups, &pushGroup{user: uid, kind: m.EventType, id: m.EventId, hint: h, inputs: []int{i}})
			if current && m.EventType == "message.revoked" {
				peer := &pb.NotificationHint{PeerId: uid, MsgId: h.MsgId}
				groups = append(groups, &pushGroup{user: h.PeerId, kind: m.EventType, id: m.EventId, hint: peer, inputs: []int{i}})
			}
		default:
			return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "unsupported private push event")
		}
	}
	return groups, nil
}

// Filter before taking the maximum. An outgoing message can follow an
// incoming one in the same batch, even in the same conversation.
func (g *pushGroup) notification(device string) (*mqtt.Notification, error) {
	id, hint := g.id, g.hint
	if g.kind == "message.new" {
		hint = new(pb.NotificationHint)
		positions := make(map[int64]int)
		for _, e := range g.updates {
			if device != "" && e.excludeDeviceID == device {
				continue
			}
			u := e.update
			if pos, ok := positions[u.ConversationId]; !ok {
				positions[u.ConversationId] = len(hint.Updates)
				hint.Updates = append(hint.Updates, u)
				id = e.id
			} else if hint.Updates[pos].LastMsgId < u.LastMsgId {
				hint.Updates[pos] = u
				id = e.id
			}
		}
		if len(hint.Updates) == 0 {
			return nil, nil
		}
		first := hint.Updates[0]
		hint.PeerId, hint.MsgId = first.PeerId, first.LastMsgId
	}
	data, err := proto.Marshal(hint)
	if err != nil {
		return nil, err
	}
	if len(hint.Updates) > 1 {
		// A multi-conversation event must not alias a single original event.
		id = fmt.Sprintf("updates-%d-%x", g.user, sha256.Sum256(data))
	}
	return &mqtt.Notification{EventId: id, EventType: g.kind, SchemaVersion: 1, Payload: data}, nil
}

func (g *pushGroup) job() (user.Hint, error) {
	n, err := g.notification("")
	job := user.Hint{UserID: g.user, Notification: n}
	if err != nil {
		return job, err
	}
	// Other devices share the default notification. Only devices that
	// sent messages in this batch can need a different set of updates.
	for _, e := range g.updates {
		device := e.excludeDeviceID
		if device == "" {
			continue
		}
		if _, ok := job.ByDevice[device]; ok {
			continue
		}
		if job.ByDevice == nil {
			job.ByDevice = make(map[string]*mqtt.Notification)
		}
		job.ByDevice[device], err = g.notification(device)
		if err != nil {
			return job, err
		}
	}
	return job, nil
}

func (s *Server) HandlePrivatePush(ctx context.Context, req *mqpb.DeliveryBatchRequest) (*mqpb.DeliveryBatchResponse, error) {
	return s.handlePrivatePush(ctx, req, func(ctx context.Context, jobs []user.Hint) []error {
		return user.PublishHints(ctx, s.mqtt, s.users, jobs)
	})
}

func (s *Server) handlePrivatePush(ctx context.Context, req *mqpb.DeliveryBatchRequest, publish func(context.Context, []user.Hint) []error) (*mqpb.DeliveryBatchResponse, error) {
	groups, err := groupPush(req)
	if err != nil {
		return nil, err
	}
	s.direct.consumed.Add(uint64(len(req.Items)))
	reply := &mqpb.DeliveryBatchResponse{Status: &pb.Status{Source: ServiceName}, Results: make([]*mqpb.DeliveryResponse, len(req.Items))}
	complete := func(g *pushGroup, err error) {
		for _, i := range g.inputs {
			// One conversation event can contribute to two jobs. Either
			// audience failing must keep the original event retryable.
			if prev := reply.Results[i]; prev != nil && (prev.Retryable || err == nil) {
				continue
			}
			res := &mqpb.DeliveryResponse{Status: &pb.Status{Source: ServiceName}}
			if err != nil {
				s.direct.retried.Add(1)
				res.Retryable = true
				res.Status.Code = int32(pb.ErrorCode_MESSAGE_PUSH_RETRY)
				res.Status.Message = "private notification could not be scheduled"
			}
			reply.Results[i] = res
		}
	}
	// MQTT route resolution accepts 100 users per call. Keep the original
	// offsets so a failed merged hint can return all of its inputs for retry.
	for len(groups) > 0 {
		n := min(100, len(groups))
		var jobs []user.Hint
		var sent []*pushGroup
		var offline offlineBatch
		for _, g := range groups[:n] {
			if g.kind == "message.peer_read" {
				share, err := s.receiptsAllowed(ctx, g.user, g.hint.PeerId)
				if err != nil || !share {
					complete(g, err)
					continue
				}
			}
			job, err := g.job()
			if err != nil {
				complete(g, err)
				continue
			}
			if g.kind == "message.new" {
				job.Prepare = g.prepare()
				var remote []*remoteMessage
				for _, u := range g.updates {
					if u.remote != nil {
						remote = append(remote, u.remote)
					}
				}
				if len(remote) > 0 {
					job.Report = func(device string, online bool) {
						if !online {
							for _, m := range remote {
								offline.add(m, g.user, device)
							}
						}
					}
				}
			}
			jobs = append(jobs, job)
			sent = append(sent, g)
		}
		if len(jobs) > 0 {
			s.direct.notifications.Add(uint64(len(jobs)))
			results := publish(ctx, jobs)
			for i, g := range sent {
				complete(g, results[i])
			}
			s.fallback(ctx, &offline)
			for i, err := range offline.failed {
				complete(&pushGroup{inputs: []int{i}}, err)
			}
		}
		groups = groups[n:]
	}
	return reply, nil
}
