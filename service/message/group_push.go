package message

import (
	"context"
	"errors"
	"log/slog"
	"sync"

	"github.com/nyan233/airim/infra/rpc"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mp "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	gp "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	user "github.com/nyan233/airim/service/user/client"
	"github.com/spaolacci/murmur3"
	"google.golang.org/protobuf/proto"
)

type groupUpdate struct {
	id, origin string
	hint       *pb.NotificationHint
}
type broadcast struct {
	topic, kind   string
	inputs        []int
	latest, other *groupUpdate
	remote        []*remoteMessage
	offline       offlineBatch
}

// Only the origin of the greatest watermark needs an alternative. Retain
// the greatest watermark sent by any other device, even for out-of-order MQ.
func (g *broadcast) add(i int, u *groupUpdate) {
	g.inputs = append(g.inputs, i)
	if g.latest == nil {
		g.latest = u
		return
	}
	if u.hint.MsgId > g.latest.hint.MsgId {
		u, g.latest = g.latest, u
	}
	if u.origin != g.latest.origin && (g.other == nil || g.other.origin == g.latest.origin || u.hint.MsgId > g.other.hint.MsgId) {
		g.other = u
	}
}

func broadcasts(req *mqpb.DeliveryBatchRequest) ([]*broadcast, error) {
	if len(req.GetItems()) == 0 || len(req.Items) > pushBatchSize {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid batch size")
	}
	groups := map[string]*broadcast{}
	var result []*broadcast
	for i, item := range req.Items {
		m := item.GetMessage()
		h := new(pb.NotificationHint)
		current := m.GetTopic() == groupPushTopic && m.GetSchemaVersion() == 2
		legacy := m.GetTopic() == legacyGroupPushTopic && m.GetSchemaVersion() == 1
		if (!current && !legacy) || m.EventId == "" || item.Partition != req.Items[0].Partition || proto.Unmarshal(m.Payload, h) != nil || h.MsgId <= 0 || h.GroupId == "" || h.GroupId != m.PartitionKey || h.PeerId != 0 || len(h.Updates) != 0 ||
			(current && m.Hash != murmur3.Sum64([]byte(h.GroupId))) ||
			(m.EventType != "message.new" && m.EventType != "message.revoked" && m.EventType != blockWritten) ||
			(m.EventType == blockWritten) != (h.BlockId != nil) || (m.EventType != "message.new" && h.ExcludeDeviceId != "") {
			return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid group push event")
		}
		if current && m.EventType == "message.new" {
			if !validQueuedEntry(h.Entries, h.MsgId) || h.Entries[0].Kind == pb.Kind_KIND_ENCRYPTED {
				return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid group message content")
			}
			h.Entries[0] = entryForDevice(h.Entries[0], 0, "")
		} else if len(h.Entries) != 0 {
			return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "unexpected group content")
		}
		g := groups[h.GroupId]
		if g == nil || m.EventType != "message.new" {
			g = &broadcast{topic: h.GroupId, kind: m.EventType}
			result = append(result, g)
			if m.EventType == "message.new" {
				groups[h.GroupId] = g
			}
		}
		if len(h.Entries) == 1 && push.Enabled() {
			g.remote = append(g.remote, &remoteMessage{input: i, source: m.EventId, entry: h.Entries[0], group: h.GroupId, groupName: h.PushGroupName, senderName: h.PushSenderName})
		}
		h.PushGroupName, h.PushSenderName = "", ""
		origin := h.ExcludeDeviceId
		h.ExcludeDeviceId = ""
		g.add(i, &groupUpdate{m.EventId, origin, h})
	}
	return result, nil
}

func (g *broadcast) request() (*mp.PublishSubscriptionRequest, error) {
	makeHint := func(u *groupUpdate) (*mp.Notification, error) {
		if u == nil {
			return nil, nil
		}
		if proto.Size(u.hint) > pushContentLimit {
			u.hint.Entries = nil
		}
		payload, err := proto.Marshal(u.hint)
		return &mp.Notification{EventId: u.id, EventType: g.kind, Payload: payload, SchemaVersion: 1}, err
	}
	n, err := makeHint(g.latest)
	if err != nil {
		return nil, err
	}
	req := &mp.PublishSubscriptionRequest{Namespace: "group", Topic: g.topic, Notification: n, OverrideDeviceId: g.latest.origin}
	if req.OverrideDeviceId != "" {
		req.OverrideNotification, err = makeHint(g.other)
	}
	return req, err
}

func (s *Server) HandleGroupPush(ctx context.Context, req *mqpb.DeliveryBatchRequest) (*mqpb.DeliveryBatchResponse, error) {
	groups, err := broadcasts(req)
	if err != nil {
		return nil, err
	}
	targets := make(map[string]*gp.PushTarget, len(groups))
	failures := make(map[string]error)
	ids := make([]string, 0, len(groups))
	for _, g := range groups {
		if _, ok := targets[g.topic]; !ok {
			ids = append(ids, g.topic)
			targets[g.topic] = nil
		}
	}
	for len(ids) > 0 {
		n := min(len(ids), 100)
		batch := ids[:n]
		ids = ids[n:]
		resp, err := s.groups.ResolvePushTargets(ctx, &gp.PushTargetsRequest{GroupIds: batch})
		for _, id := range batch {
			if err != nil {
				failures[id] = err
				continue
			}
			targets[id] = resp.GetGroups()[id]
		}
	}
	discover := sync.OnceValues(func() ([]rpc.Node, error) {
		nodes, err := rpc.Discover(ctx, "mqtt")
		if err == nil && len(nodes) == 0 {
			err = rpc.ErrNoNodes
		}
		return nodes, err
	})
	return s.deliverBroadcasts(req, groups, func(g *broadcast) error {
		if err := failures[g.topic]; err != nil {
			return err
		}
		target := targets[g.topic]
		if target == nil {
			return errors.New("missing group push target")
		}
		r, e := g.request()
		if e != nil {
			return e
		}
		if g.kind == "message.new" {
			// Subscription refresh is asynchronous. A departed member must
			// not receive content while an old subscription is still bound.
			if target.Subscription {
				target = &gp.PushTarget{Paginated: true}
			}
			return s.publishMembers(ctx, r, target, g)
		}
		if !target.Subscription {
			return s.publishMembers(ctx, r, target, g)
		}
		nodes, err := discover()
		if err != nil {
			return err
		}
		send := func(node rpc.Node) error {
			result, e := mqtt.NewClient(node.Address).PublishSubscription(ctx, &mp.PublishSubscriptionRequest{
				NodeId: node.ID, Namespace: r.Namespace, Topic: r.Topic, Notification: r.Notification, OverrideDeviceId: r.OverrideDeviceId, OverrideNotification: r.OverrideNotification})
			if e != nil {
				return e
			}
			if result == nil {
				return errors.New("missing MQTT broadcast response")
			}
			if result.Failed != 0 {
				slog.WarnContext(ctx, "group device enqueue failed", "node", node.ID, "group", g.topic, "failed", result.Failed)
			}
			return result.RPCError()
		}
		if len(nodes) == 1 {
			return send(nodes[0])
		}
		done := make(chan error, len(nodes))
		for _, node := range nodes {
			go func() { done <- send(node) }()
		}
		for range nodes {
			if e := <-done; e != nil {
				return e
			}
		}
		return nil
	}), nil
}

func (s *Server) deliverBroadcasts(req *mqpb.DeliveryBatchRequest, groups []*broadcast, send func(*broadcast) error) *mqpb.DeliveryBatchResponse {
	s.direct.consumed.Add(uint64(len(req.Items)))
	reply := &mqpb.DeliveryBatchResponse{Status: &pb.Status{Source: ServiceName}, Results: make([]*mqpb.DeliveryResponse, len(req.Items))}
	for _, g := range groups {
		s.direct.notifications.Add(1)
		err := send(g)
		for _, i := range g.inputs {
			r := &mqpb.DeliveryResponse{Status: &pb.Status{Source: ServiceName}}
			if err != nil || g.offline.failed[i] != nil {
				s.direct.retried.Add(1)
				r.Retryable = true
				r.Status.Code = int32(pb.ErrorCode_MESSAGE_PUSH_RETRY)
				r.Status.Message = "group notification could not be scheduled"
			}
			reply.Results[i] = r
		}
	}
	return reply
}

// The private dispatcher filters active logins, batches by node and enqueues
// to all affected brokers concurrently. The override is only for the origin
// device, not the sender's other logged-in devices.
func memberHints(r *mp.PublishSubscriptionRequest, ids []int64) []user.Hint {
	var overrides map[string]*mp.Notification
	if r.OverrideDeviceId != "" {
		overrides = map[string]*mp.Notification{r.OverrideDeviceId: r.OverrideNotification}
	}
	hints := make([]user.Hint, len(ids))
	for i, id := range ids {
		hints[i] = user.Hint{UserID: id, Notification: r.Notification, ByDevice: overrides}
	}
	return hints
}

func (s *Server) publishMembers(ctx context.Context, r *mp.PublishSubscriptionRequest, target *gp.PushTarget, group *broadcast) error {
	var after int64
	for {
		ids := target.UserIds
		joined := target.JoinedAfter
		var next int64
		if target.Paginated {
			page, err := s.groups.ListDeliveryMembers(ctx, &gp.DeliveryRequest{GroupId: r.Topic, AfterUserId: after, Limit: 100})
			if err != nil {
				return err
			}
			ids, next = page.UserIds, page.NextUserId
			joined = page.JoinedAfter
			if next != 0 && next <= after {
				return errors.New("invalid member cursor")
			}
		}
		if len(ids) > 100 {
			return errors.New("oversized member page")
		}
		if len(ids) > 0 {
			jobs := memberHints(r, ids)
			if group.kind == "message.new" && len(joined) > 0 {
				// The batch can be consumed after a leave and rejoin. Never deliver
				// historical payloads, even via the alternative for the origin device.
				keep := jobs[:0]
				for _, j := range jobs {
					head := joined[j.UserID]
					if head >= group.latest.hint.MsgId {
						continue
					}
					if group.other != nil && head >= group.other.hint.MsgId && r.OverrideDeviceId != "" {
						j.ByDevice = map[string]*mp.Notification{r.OverrideDeviceId: nil}
					}
					keep = append(keep, j)
				}
				jobs = keep
			}
			if len(group.remote) > 0 {
				for i := range jobs {
					uid := jobs[i].UserID
					jobs[i].Report = func(device string, online bool) {
						if !online {
							for _, m := range group.remote {
								if m.entry.MsgId > joined[uid] {
									group.offline.add(m, uid, device)
								}
							}
						}
					}
				}
			}
			err := errors.Join(user.PublishHints(ctx, s.mqtt, s.users, jobs)...)
			if len(group.offline.devices) > 0 {
				s.fallback(ctx, &group.offline)
			}
			if err != nil {
				return err
			}
		}
		if next == 0 {
			return nil
		}
		after = next
	}
}
