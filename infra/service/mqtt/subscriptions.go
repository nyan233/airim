package main

import (
	"context"
	"slices"
	"time"

	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"google.golang.org/protobuf/proto"
)

// Guarded by Server.mu, with the same lifetime as device topic subscriptions.
// There is one topic set per (user, namespace), even on multi-device nodes.
type subscriptionIndex struct {
	users  map[int64]*localUser
	topics map[topicKey]map[int64]*subscription
}
type topicKey struct{ namespace, topic string }
type localUser struct {
	online int
	sets   []*subscription
}
type binding struct {
	conn    *wsConn
	expires int64
}
type subscription struct {
	namespace string
	version   uint64
	topics    []string
	bindings  []binding
}

func (s *Server) trackSubscription(w *wsConn) {
	idx := &s.subscriptions
	if idx.users == nil {
		idx.users = make(map[int64]*localUser)
		idx.topics = make(map[topicKey]map[int64]*subscription)
	}
	if idx.users[w.userID] == nil {
		idx.users[w.userID] = &localUser{}
	}
	idx.users[w.userID].online++
	w.subscribed = true
}

func (idx *subscriptionIndex) unlink(uid int64, set *subscription) {
	for _, name := range set.topics {
		k := topicKey{set.namespace, name}
		delete(idx.topics[k], uid)
		if len(idx.topics[k]) == 0 {
			delete(idx.topics, k)
		}
	}
}

func (s *Server) releaseSubscriptions(w *wsConn) {
	if !w.subscribed {
		return
	}
	w.subscribed = false
	idx := &s.subscriptions
	u := idx.users[w.userID]
	if u == nil {
		return
	}
	u.online--
	for _, set := range u.sets {
		if u.online == 0 {
			idx.unlink(w.userID, set)
		} else {
			set.bindings = slices.DeleteFunc(set.bindings, func(b binding) bool { return b.conn == w })
		}
	}
	if u.online == 0 {
		delete(idx.users, w.userID)
	}
}

func (s *Server) SetSubscriptions(_ context.Context, req *pb.SetSubscriptionsRequest) (*pb.SetSubscriptionsResponse, error) {
	v, err := s.bind(req)
	return &pb.SetSubscriptionsResponse{Status: resultStatus(err), Version: v}, nil
}

func (s *Server) bind(req *pb.SetSubscriptionsRequest) (uint64, error) {
	if req.GetUserId() <= 0 || req.NodeId != s.nodeID || !validName.MatchString(req.Namespace) {
		return 0, reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid subscription scope")
	}
	for _, name := range req.Topics {
		if !validName.MatchString(name) {
			return 0, reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid subscription topic")
		}
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if err := s.available(); err != nil {
		return 0, err
	}
	var w *wsConn
	if ref := req.Connection; ref != nil {
		w = s.active[ref.DeviceId]
		if ref.NodeId != s.nodeID || w == nil || w.closed.Load() || w.userID != req.UserId || w.connectionID != ref.ConnectionId || !w.subscribed || req.AuthExpiresAt <= time.Now().Unix() {
			return 0, reject(pb.ErrorCode_MQTT_VERSION_CONFLICT, "connection or login expired")
		}
	}
	idx := &s.subscriptions
	u := idx.users[req.UserId]
	if u == nil {
		return req.Version, nil
	}
	var set *subscription
	for _, existing := range u.sets {
		if existing.namespace == req.Namespace {
			set = existing
			break
		}
	}
	// A membership refresh can arrive after SUBACK but before the initial bind.
	// Remember its revision, without authorizing any new connection.
	if set == nil || set.version < req.Version {
		if set == nil {
			set = &subscription{namespace: req.Namespace}
			u.sets = append(u.sets, set)
		} else {
			idx.unlink(req.UserId, set)
		}
		set.version = req.Version
		set.topics = slices.Clone(req.Topics)
		for _, name := range set.topics {
			k := topicKey{req.Namespace, name}
			if idx.topics[k] == nil {
				idx.topics[k] = make(map[int64]*subscription)
			}
			idx.topics[k][req.UserId] = set
		}
	}
	if w != nil {
		for i, b := range set.bindings {
			if b.conn == w {
				set.bindings[i].expires = max(b.expires, req.AuthExpiresAt)
				return set.version, nil
			}
		}
		set.bindings = append(set.bindings, binding{w, req.AuthExpiresAt})
	}
	return set.version, nil
}

func encodeHint(n *pb.Notification) ([]byte, error) {
	if n == nil || !validName.MatchString(n.EventId) || !validName.MatchString(n.EventType) || n.SchemaVersion == 0 || proto.Size(n) > 64<<10 {
		return nil, reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid notification")
	}
	if n.CreatedAtMs == 0 {
		n = proto.Clone(n).(*pb.Notification)
		n.CreatedAtMs = time.Now().UnixMilli()
	}
	data, err := proto.Marshal(n)
	if err != nil || len(data) > 64<<10 {
		return nil, reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid notification encoding")
	}
	return data, nil
}

func (s *Server) PublishSubscription(ctx context.Context, req *pb.PublishSubscriptionRequest) (*pb.PublishSubscriptionResponse, error) {
	res := &pb.PublishSubscriptionResponse{}
	res.Status = resultStatus(s.broadcast(ctx, req, res))
	return res, nil
}

func (s *Server) broadcast(ctx context.Context, req *pb.PublishSubscriptionRequest, res *pb.PublishSubscriptionResponse) error {
	if req == nil || req.NodeId != s.nodeID || !validName.MatchString(req.Namespace) || !validName.MatchString(req.Topic) || req.OverrideDeviceId == "" && req.OverrideNotification != nil {
		return reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid broadcast")
	}
	data, err := encodeHint(req.Notification)
	if err != nil {
		return err
	}
	var alt []byte
	if req.OverrideNotification != nil {
		alt, err = encodeHint(req.OverrideNotification)
		if err != nil {
			return err
		}
	}
	k := topicKey{req.Namespace, req.Topic}
	// Snapshot recipients, not payloads. Never hold the node lock over a fanout.
	s.mu.Lock()
	if err := s.available(); err != nil {
		s.mu.Unlock()
		return err
	}
	members := s.subscriptions.topics[k]
	targets := make([]*wsConn, 0, len(members))
	for _, set := range members {
		for _, b := range set.bindings {
			targets = append(targets, b.conn)
		}
	}
	s.mu.Unlock()
	for _, w := range targets {
		if err := ctx.Err(); err != nil {
			return err
		}
		payload := data
		if w.deviceID == req.OverrideDeviceId {
			payload = alt
			if payload == nil {
				continue
			}
		}
		s.mu.Lock()
		// A leave, logout, expiry or takeover may have raced the snapshot.
		set := s.subscriptions.topics[k][w.userID]
		if set != nil && !w.closed.Load() && s.active[w.deviceID] == w {
			for _, b := range set.bindings {
				if b.conn != w || b.expires <= time.Now().Unix() {
					continue
				}
				res.Matched++
				if err := w.publish(payload); err != nil {
					res.Failed++
					s.dropped.Add(1)
				} else {
					res.Published++
				}
				break
			}
		}
		s.mu.Unlock()
	}
	return nil
}
