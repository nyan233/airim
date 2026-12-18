package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"errors"
	"fmt"
	"log/slog"
	"slices"
	"sort"
	"strconv"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

func (s *Server) operation(id string) (*pb.Operation, error) {
	for _, operation := range s.catalog.Operations {
		if operation.Id == id {
			return operation, nil
		}
	}
	raw, err := s.loadRaw(context.Background(), "operation/"+keyName(id))
	if err != nil || len(raw) == 0 {
		return nil, err
	}
	result := new(pb.Operation)
	err = proto.Unmarshal(raw, result)
	return result, err
}
func operationHash(action string, req *pb.AdminRequest) []byte {
	data, _ := proto.MarshalOptions{Deterministic: true}.Marshal(req)
	hash := sha256.Sum256(append([]byte(action+"\x00"), data...))
	return hash[:]
}
func (s *Server) newOperation(ctx context.Context, action, target string, req *pb.AdminRequest) *pb.Operation {
	return &pb.Operation{Id: req.OperationId, Action: action, Actor: rpc.HeadersFromContext(ctx).FromService, Reason: req.Reason, Target: target, State: "SUCCEEDED", CreatedAtMs: time.Now().UnixMilli(), Headers: headersFrom(ctx), RequestHash: operationHash(action, req), ConfigVersion: s.version + 1, Partitions: append([]uint32(nil), req.Partitions...)}
}
func (s *Server) operationView(op *pb.Operation) *pb.Operation {
	result := proto.Clone(op).(*pb.Operation)
	if s.finished[op.Id] {
		result.State = "SUCCEEDED"
		return result
	}
	if op.State == "PAUSING" {
		if s.activeOperation(op) > 0 {
			result.State = "PAUSING"
		} else {
			result.State = "SUCCEEDED"
		}
	}
	if op.Action == "CreateReplay" {
		result.State = "SUCCEEDED"
		if sub := s.subscription(op.Target); sub != nil && s.unfinished(sub) > 0 {
			result.State = "RUNNING"
		}
	}
	if op.Action == "DrainNode" && op.State == "DRAINING" && s.inflight == 0 && len(s.publishing) == 0 {
		result.State = "SUCCEEDED"
	}
	return result
}
func (s *Server) activeOperation(op *pb.Operation) int {
	result := 0
	for _, d := range s.states {
		if d.SubscriptionId == op.Target && d.State == pb.DeliveryState_INFLIGHT && (len(op.Partitions) == 0 || slices.Contains(op.Partitions, d.Location.Partition)) {
			result++
		}
	}
	return result
}
func (s *Server) completeOperations() error {
	for _, op := range s.catalog.Operations {
		if s.finished[op.Id] || (op.State != "PAUSING" && op.State != "RUNNING") {
			continue
		}
		if s.operationView(op).State == "SUCCEEDED" {
			if err := s.saveRaw(context.Background(), "finished/"+op.Id, []byte{1}); err != nil {
				return err
			}
			s.finished[op.Id] = true
		}
	}
	return nil
}
func (s *Server) activeFor(sub string) int {
	result := 0
	for _, d := range s.states {
		if d.SubscriptionId == sub && d.State == pb.DeliveryState_INFLIGHT {
			result++
		}
	}
	return result
}
func (s *Server) unfinished(sub *pb.Subscription) uint64 {
	var result uint64
	for partition := range s.logs[sub.Topic] {
		start, end := s.bounds(sub, uint32(partition))
		start = max(start, s.cursorCache[partitionKey(sub.Id, uint32(partition))])
		for offset := start; offset < end; offset++ {
			d := s.states[deliveryKey(sub.Id, uint32(partition), offset)]
			if d == nil || d.State != pb.DeliveryState_COMPLETED {
				result++
			}
		}
	}
	return result
}
func (s *Server) admin(ctx context.Context, req *pb.AdminRequest, action string) (response *pb.AdminResponse, resultErr error) {
	defer func() {
		if req == nil {
			return
		}
		switch action {
		case "CreateTopic", "UpdateTopic", "DeleteTopic", "CreateSubscription", "UpdateSubscription", "DeleteSubscription", "PausePublish", "ResumePublish", "PauseDelivery", "ResumeDelivery", "RetryDelivery", "CreateReplay", "DrainNode":
			code := response.GetStatus().GetCode()
			slog.InfoContext(ctx, "mq admin operation", "module", "mq.admin", "action", action, "operation_id", req.OperationId, "reason", req.Reason, "topic", req.Topic, "subscription_id", req.SubscriptionId, "code", code, "error", resultErr)
		}
	}()
	if action == "RetryDelivery" || action == "UpdateSubscription" || action == "DeleteSubscription" {
		s.flushMu.Lock()
		defer s.flushMu.Unlock()
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if req == nil {
		return failure(pb.ErrorCode_MQ_INVALID_ARGUMENT, "request required"), nil
	}
	if action == "GetNodeStatus" || action == "ListNodes" {
		if req.NodeId != "" && req.NodeId != s.nodeID {
			return failure(pb.ErrorCode_MQ_NOT_FOUND, "node not found"), nil
		}
		node := &pb.Node{Id: s.nodeID, Ready: s.ready && s.fatal == nil, Draining: s.draining, AppliedVersion: s.version, OwnerEpoch: s.epoch, Inflight: uint64(s.inflight)}
		if s.fatal != nil {
			node.Error = s.fatal.Error()
		}
		return &pb.AdminResponse{Nodes: []*pb.Node{node}, DesiredVersion: s.version, AppliedVersion: s.version, Complete: true, CollectedAtMs: time.Now().UnixMilli()}, nil
	}
	writes := map[string]bool{"CreateTopic": true, "UpdateTopic": true, "DeleteTopic": true, "CreateSubscription": true, "UpdateSubscription": true, "DeleteSubscription": true, "PausePublish": true, "ResumePublish": true, "PauseDelivery": true, "ResumeDelivery": true, "RetryDelivery": true, "CreateReplay": true, "DrainNode": true}
	if !writes[action] {
		return s.query(ctx, req, action)
	}
	if !validName.MatchString(req.OperationId) || req.Reason == "" || len(req.Reason) > 1024 {
		return failure(pb.ErrorCode_MQ_INVALID_ARGUMENT, "operation_id and reason required"), nil
	}
	existing, err := s.operation(req.OperationId)
	if err != nil {
		return failure(rpcerror.SystemError, err.Error()), nil
	}
	if existing != nil {
		if !bytes.Equal(existing.RequestHash, operationHash(action, req)) {
			return failure(pb.ErrorCode_MQ_VERSION_CONFLICT, "operation_id reused with different request"), nil
		}
		return &pb.AdminResponse{Operations: []*pb.Operation{s.operationView(existing)}, DesiredVersion: s.version, AppliedVersion: s.version}, nil
	}
	if s.draining || s.fatal != nil {
		return failure(pb.ErrorCode_MQ_BUSY, "node draining or storage unavailable"), nil
	}
	if action == "RetryDelivery" || action == "DrainNode" {
		return s.runtimeOperation(ctx, req, action)
	}
	next := proto.Clone(s.catalog).(*pb.Catalog)
	target := req.Topic
	topic := s.topic(req.Topic)
	sub := s.subscription(req.SubscriptionId)
	check := func(actual uint64) bool { return req.ExpectedVersion == actual }
	bad := func(code pb.ErrorCode, text string) (*pb.AdminResponse, error) { return failure(code, text), nil }
	switch action {
	case "CreateTopic":
		t := req.TopicConfig
		if t == nil {
			return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "topic_config required")
		}
		if s.topic(t.Name) != nil {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, "topic already exists")
		}
		if req.ExpectedVersion != 0 {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, "create expects version 0")
		}
		for _, op := range s.catalog.Operations {
			if op.Action == action && op.Target == t.Name {
				return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, "deleted topic name is reserved")
			}
		}
		t = proto.Clone(t).(*pb.Topic)
		t.Version = 1
		if err := validateTopic(t); err != nil {
			return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, err.Error())
		}
		if err := s.openLogs(t); err != nil {
			s.failStorage(err)
			return failure(rpcerror.SystemError, err.Error()), nil
		}
		next.Topics = append(next.Topics, t)
		target = t.Name
	case "UpdateTopic", "PausePublish", "ResumePublish", "DeleteTopic":
		if topic == nil {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "topic not found")
		}
		if !check(topic.Version) {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, fmt.Sprintf("current topic version %d", topic.Version))
		}
		if action == "DeleteTopic" {
			if !topic.PublishPaused {
				return bad(pb.ErrorCode_MQ_BUSY, "pause publication before deletion")
			}
			for _, sub := range s.catalog.Subscriptions {
				if sub.Topic == topic.Name {
					return bad(pb.ErrorCode_MQ_BUSY, "remove subscriptions before deletion")
				}
			}
			// Retained logs are never recursively deleted through an RPC.
			if s.bytes[topic.Name]+s.reserved[topic.Name] != 0 {
				return bad(pb.ErrorCode_MQ_BUSY, "topic still retains messages")
			}
			next.Topics = slices.DeleteFunc(next.Topics, func(t *pb.Topic) bool { return t.Name == topic.Name })
		} else {
			updated := proto.Clone(topic).(*pb.Topic)
			if action == "UpdateTopic" {
				if req.TopicConfig == nil || req.TopicConfig.Name != topic.Name {
					return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "matching topic_config required")
				}
				updated = proto.Clone(req.TopicConfig).(*pb.Topic)
				if updated.Mode != topic.Mode || updated.Partitions != topic.Partitions || updated.SyncMode != topic.SyncMode {
					return bad(pb.ErrorCode_MQ_ORDER_CONFLICT, "mode, sync policy and physical partitions require a migration")
				}
				if updated.MaxBytes < s.bytes[topic.Name]+s.reserved[topic.Name] {
					return bad(pb.ErrorCode_MQ_CAPACITY_EXCEEDED, "capacity below stored bytes")
				}
			} else {
				updated.PublishPaused = action == "PausePublish"
			}
			updated.Version = topic.Version + 1
			for i, t := range next.Topics {
				if t.Name == topic.Name {
					next.Topics[i] = updated
				}
			}
		}
	case "CreateSubscription":
		v := req.SubscriptionConfig
		if v == nil {
			return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "subscription_config required")
		}
		if s.subscription(v.Id) != nil || req.ExpectedVersion != 0 {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, "subscription exists or create version is not zero")
		}
		if s.reservedSubscription(v.Id) {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, "subscription id is reserved")
		}
		v = proto.Clone(v).(*pb.Subscription)
		v.Version = 1
		if len(v.ReplayRanges) != 0 {
			return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "use CreateReplay for bounded replay")
		}
		if err := validateSubscription(v, s.topic(v.Topic)); err != nil {
			return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, err.Error())
		}
		next.Subscriptions = append(next.Subscriptions, v)
		target = v.Id
	case "UpdateSubscription", "DeleteSubscription", "PauseDelivery", "ResumeDelivery", "CreateReplay":
		if sub == nil {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "subscription not found")
		}
		target = sub.Id
		if !check(sub.Version) {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, fmt.Sprintf("current subscription version %d", sub.Version))
		}
		if action == "DeleteSubscription" {
			if !sub.Paused || s.activeFor(sub.Id) > 0 || s.unfinished(sub) > 0 {
				return bad(pb.ErrorCode_MQ_BUSY, "subscription must be paused, drained and fully completed")
			}
			if err := s.syncSubscription(sub); err != nil {
				return failure(rpcerror.SystemError, err.Error()), nil
			}
			next.Subscriptions = slices.DeleteFunc(next.Subscriptions, func(v *pb.Subscription) bool { return v.Id == sub.Id })
		} else if action == "CreateReplay" {
			if !validName.MatchString(req.ReplaySubscriptionId) || s.subscription(req.ReplaySubscriptionId) != nil || s.reservedSubscription(req.ReplaySubscriptionId) || len(req.ReplayRanges) == 0 {
				return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "new replay subscription id and ranges required")
			}
			v := proto.Clone(sub).(*pb.Subscription)
			v.Id = req.ReplaySubscriptionId
			v.Version = 1
			v.Paused = false
			v.PausedPartitions = nil
			v.ReplayRanges = req.ReplayRanges
			if err := validateSubscription(v, s.topic(v.Topic)); err != nil {
				return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, err.Error())
			}
			for _, r := range v.ReplayRanges {
				if r.StartOffset < s.logs[v.Topic][r.Partition].base || r.EndOffset >= s.logs[v.Topic][r.Partition].next {
					return bad(pb.ErrorCode_MQ_HISTORY_LOST, "replay range is outside stored history")
				}
			}
			next.Subscriptions = append(next.Subscriptions, v)
			target = v.Id
		} else {
			v := proto.Clone(sub).(*pb.Subscription)
			if action == "UpdateSubscription" {
				if req.SubscriptionConfig == nil || req.SubscriptionConfig.Id != sub.Id || req.SubscriptionConfig.Topic != sub.Topic {
					return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "matching subscription_config required")
				}
				v = proto.Clone(req.SubscriptionConfig).(*pb.Subscription)
				if !proto.Equal(&pb.Subscription{ReplayRanges: v.ReplayRanges}, &pb.Subscription{ReplayRanges: sub.ReplayRanges}) {
					return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "replay ranges are immutable")
				}
				if (v.TargetService != sub.TargetService || v.TargetMethod != sub.TargetMethod || v.BatchSize != sub.BatchSize || v.RetryUnknown != sub.RetryUnknown) && (!sub.Paused || s.activeFor(sub.Id) > 0) {
					return bad(pb.ErrorCode_MQ_BUSY, "pause and drain before changing target")
				}
				if v.RetryUnknown != sub.RetryUnknown {
					if err := s.syncSubscription(sub); err != nil {
						return failure(rpcerror.SystemError, err.Error()), nil
					}
				}
			} else if len(req.Partitions) == 0 {
				v.Paused = action == "PauseDelivery"
				if !v.Paused {
					v.PausedPartitions = nil
				}
			} else {
				if action == "ResumeDelivery" && v.Paused {
					v.Paused = false
					v.PausedPartitions = nil
					for part := uint32(0); part < s.topic(sub.Topic).Partitions; part++ {
						v.PausedPartitions = append(v.PausedPartitions, part)
					}
				}
				for _, part := range req.Partitions {
					if part >= s.topic(sub.Topic).Partitions {
						return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "partition outside topic")
					}
					if action == "PauseDelivery" {
						if !slices.Contains(v.PausedPartitions, part) {
							v.PausedPartitions = append(v.PausedPartitions, part)
						}
					} else {
						v.PausedPartitions = slices.DeleteFunc(v.PausedPartitions, func(p uint32) bool { return p == part })
					}
				}
			}
			v.Version = sub.Version + 1
			for i, old := range next.Subscriptions {
				if old.Id == sub.Id {
					next.Subscriptions[i] = v
				}
			}
		}
	default:
		return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "unknown mutation")
	}
	if err := validateCatalog(next); err != nil {
		return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, err.Error())
	}
	operation := s.newOperation(ctx, action, target, req)
	if action == "PauseDelivery" && s.activeOperation(operation) > 0 {
		operation.State = "PAUSING"
	}
	if action == "CreateReplay" {
		operation.State = "RUNNING"
	}
	next.Operations = append(next.Operations, operation)
	sortedTopics(next)
	if proto.Size(next) > 4<<20 {
		return bad(pb.ErrorCode_MQ_CAPACITY_EXCEEDED, "configuration and audit catalog is full")
	}
	version, err := s.store.Save(ctx, next, s.version)
	if err != nil {
		if errors.Is(err, errCAS) {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, "catalog changed; refresh and retry")
		}
		return failure(rpcerror.SystemError, err.Error()), nil
	}
	if action == "DeleteSubscription" {
		delete(s.flows, sub.Id)
	}
	s.catalog = next
	s.version = version
	s.signal()
	return &pb.AdminResponse{Operations: []*pb.Operation{s.operationView(operation)}, DesiredVersion: s.version, AppliedVersion: s.version}, nil
}
func (s *Server) reservedSubscription(id string) bool {
	for _, op := range s.catalog.Operations {
		if (op.Action == "CreateSubscription" || op.Action == "CreateReplay") && op.Target == id {
			return true
		}
	}
	return false
}
func (s *Server) runtimeOperation(ctx context.Context, req *pb.AdminRequest, action string) (*pb.AdminResponse, error) {
	bad := func(code pb.ErrorCode, text string) (*pb.AdminResponse, error) { return failure(code, text), nil }
	var delivery *pb.Delivery
	if action == "RetryDelivery" {
		sub := s.subscription(req.SubscriptionId)
		if sub == nil {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "subscription not found")
		}
		if req.ExpectedVersion != sub.Version {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, "subscription version changed")
		}
		current := s.states[deliveryKey(sub.Id, req.Partition, req.Offset)]
		if current == nil {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "delivery has not failed")
		}
		if current.State != pb.DeliveryState_RETRY && current.State != pb.DeliveryState_BLOCKED {
			return bad(pb.ErrorCode_MQ_BUSY, "delivery is in flight or completed")
		}
		// Ordered retry is local to the hash, even with an older gap on disk.
		part := s.logs[sub.Topic][req.Partition]
		if s.topic(sub.Topic).Mode == pb.DeliveryMode_ORDERED {
			start, _ := s.bounds(sub, req.Partition)
			for i := max(start, s.cursorCache[partitionKey(sub.Id, req.Partition)]); i < req.Offset; i++ {
				if part.info(i).hash == part.info(req.Offset).hash && s.states[deliveryKey(sub.Id, req.Partition, i)].GetState() != pb.DeliveryState_COMPLETED {
					return bad(pb.ErrorCode_MQ_ORDER_CONFLICT, "only the unfinished hash head can retry")
				}
			}
		}
		if err := part.queue.Sync(); err != nil {
			s.failStorage(err)
			return failure(rpcerror.SystemError, err.Error()), nil
		}
		delivery = proto.Clone(current).(*pb.Delivery)
		delivery.State = pb.DeliveryState_RETRY
		delivery.NextRetryAtMs = 0
	} else {
		if req.NodeId != "" && req.NodeId != s.nodeID {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "node not found")
		}
		if req.ExpectedVersion != s.epoch {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, "owner epoch changed")
		}
	}
	target := req.SubscriptionId
	if action == "DrainNode" {
		target = s.nodeID
	}
	op := s.newOperation(ctx, action, target, req)
	op.ConfigVersion = s.version
	if action == "DrainNode" {
		op.State = "DRAINING"
	}
	data, _ := proto.Marshal(op)
	entries := []*pb.StateEntry{{Key: "operation/" + keyName(op.Id), Value: data}}
	if delivery != nil {
		data, _ = proto.Marshal(delivery)
		entries = append(entries, &pb.StateEntry{Key: deliveryKey(delivery.SubscriptionId, delivery.Location.Partition, delivery.Location.Offset), Value: data})
	}
	err := s.engine.write(context.Background(), entries...)
	if err != nil {
		s.failStorage(err)
		return failure(rpcerror.SystemError, err.Error()), nil
	}
	if delivery != nil {
		s.states[deliveryKey(delivery.SubscriptionId, delivery.Location.Partition, delivery.Location.Offset)] = delivery
		if pending := s.dirty[partitionKey(delivery.SubscriptionId, delivery.Location.Partition)]; pending != nil {
			delete(pending.outcomes, delivery.Location.Offset)
		}
		s.signal()
	} else {
		s.draining = true
		s.ready = false
		if s.stop != nil {
			s.stop()
		}
	}
	return &pb.AdminResponse{Operations: []*pb.Operation{s.operationView(op)}}, nil
}

func pageSize(req *pb.AdminRequest) int {
	if req.PageSize == 0 {
		return 50
	}
	return int(min(req.PageSize, 200))
}
func (s *Server) query(ctx context.Context, req *pb.AdminRequest, action string) (*pb.AdminResponse, error) {
	out := &pb.AdminResponse{DesiredVersion: s.version, AppliedVersion: s.version, CollectedAtMs: time.Now().UnixMilli(), Complete: true}
	bad := func(code pb.ErrorCode, text string) (*pb.AdminResponse, error) { return failure(code, text), nil }
	limit := pageSize(req)
	switch action {
	case "GetTopic":
		t := s.topic(req.Topic)
		if t == nil {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "topic not found")
		}
		out.Topics = []*pb.Topic{proto.Clone(t).(*pb.Topic)}
	case "ListTopics":
		for _, t := range s.catalog.Topics {
			if t.Name > req.PageToken {
				if len(out.Topics) == limit {
					out.NextPageToken = out.Topics[len(out.Topics)-1].Name
					break
				}
				out.Topics = append(out.Topics, proto.Clone(t).(*pb.Topic))
			}
		}
	case "GetSubscription":
		sub := s.subscription(req.SubscriptionId)
		if sub == nil {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "subscription not found")
		}
		out.Subscriptions = []*pb.Subscription{proto.Clone(sub).(*pb.Subscription)}
	case "ListSubscriptions":
		for _, sub := range s.catalog.Subscriptions {
			if sub.Id > req.PageToken && (req.Topic == "" || sub.Topic == req.Topic) {
				if len(out.Subscriptions) == limit {
					out.NextPageToken = out.Subscriptions[len(out.Subscriptions)-1].Id
					break
				}
				out.Subscriptions = append(out.Subscriptions, proto.Clone(sub).(*pb.Subscription))
			}
		}
	case "GetMessage", "ListMessages":
		if s.topic(req.Topic) == nil || int(req.Partition) >= len(s.logs[req.Topic]) {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "topic or partition not found")
		}
		offset := req.Offset
		if req.PageToken != "" {
			value, err := strconv.ParseUint(req.PageToken, 10, 64)
			if err != nil {
				return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "invalid page token")
			}
			offset = value
		}
		part := s.logs[req.Topic][req.Partition]
		if action == "ListMessages" && req.PageToken == "" && offset == 0 {
			offset = part.base
		}
		if offset < part.base {
			return bad(pb.ErrorCode_MQ_HISTORY_LOST, "message has expired")
		}
		end := part.next
		if action == "GetMessage" {
			if offset >= end {
				return bad(pb.ErrorCode_MQ_NOT_FOUND, "message not found")
			}
			end = offset + 1
		}
		total := 0
		for offset < end && len(out.Messages) < limit {
			msg, err := s.read(ctx, req.Topic, req.Partition, offset)
			if err != nil {
				return bad(pb.ErrorCode_MQ_HISTORY_LOST, err.Error())
			}
			if total+proto.Size(msg) > 4<<20 {
				break
			}
			out.Messages = append(out.Messages, msg)
			total += proto.Size(msg)
			offset++
		}
		if offset < end {
			out.NextPageToken = strconv.FormatUint(offset, 10)
		}
	case "GetDelivery", "ListDeliveries":
		sub := s.subscription(req.SubscriptionId)
		if sub == nil || int(req.Partition) >= len(s.logs[sub.GetTopic()]) {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "subscription or partition not found")
		}
		offset := req.Offset
		if req.PageToken != "" {
			value, err := strconv.ParseUint(req.PageToken, 10, 64)
			if err != nil {
				return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "invalid page token")
			}
			offset = value
		}
		base := s.logs[sub.Topic][req.Partition].base
		if action == "ListDeliveries" && req.PageToken == "" && offset == 0 {
			offset = base
		}
		if offset < base {
			return bad(pb.ErrorCode_MQ_HISTORY_LOST, "delivery has expired")
		}
		start, end := s.bounds(sub, req.Partition)
		offset = max(offset, start)
		if action == "GetDelivery" {
			if req.Offset < start || offset >= end {
				return bad(pb.ErrorCode_MQ_NOT_FOUND, "delivery not found")
			}
			end = offset + 1
		}
		for offset < end && len(out.Deliveries) < limit {
			d := s.states[deliveryKey(sub.Id, req.Partition, offset)]
			if d == nil {
				msg, err := s.read(ctx, sub.Topic, req.Partition, offset)
				if err != nil {
					return bad(pb.ErrorCode_MQ_HISTORY_LOST, err.Error())
				}
				d = &pb.Delivery{Location: &pb.Location{Topic: sub.Topic, Partition: req.Partition, Offset: offset}, SubscriptionId: sub.Id, EventId: msg.EventId}
				if offset < s.cursorCache[partitionKey(sub.Id, req.Partition)] {
					d.State = pb.DeliveryState_COMPLETED
				}
			}
			out.Deliveries = append(out.Deliveries, proto.Clone(d).(*pb.Delivery))
			offset++
		}
		if offset < end {
			out.NextPageToken = strconv.FormatUint(offset, 10)
		}
	case "GetTopicStats", "ListPartitions", "GetSubscriptionStats":
		topic := s.topic(req.Topic)
		sub := s.subscription(req.SubscriptionId)
		if action == "GetSubscriptionStats" {
			if sub == nil {
				return bad(pb.ErrorCode_MQ_NOT_FOUND, "subscription not found")
			}
			topic = s.topic(sub.Topic)
		}
		if topic == nil {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "topic not found")
		}
		out.StoredBytes = s.bytes[topic.Name]
		if sub != nil && sub.Topic != topic.Name {
			return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "subscription does not belong to topic")
		}
		subs := []*pb.Subscription{sub}
		if action == "GetTopicStats" && sub == nil {
			subs = nil
			for _, candidate := range s.catalog.Subscriptions {
				if candidate.Topic == topic.Name {
					subs = append(subs, candidate)
				}
			}
			if len(subs) == 0 {
				subs = []*pb.Subscription{nil}
			}
		}
		for _, sub := range subs {
			for p, part := range s.logs[topic.Name] {
				stat := &pb.PartitionStats{Partition: uint32(p), NextOffset: part.next, BaseOffset: part.base}
				if sub != nil {
					stat.SubscriptionId = sub.Id
					start, end := s.bounds(sub, uint32(p))
					next := max(start, s.cursorCache[partitionKey(sub.Id, uint32(p))])
					if next > start {
						stat.HasCompleted = true
						stat.CompletedThrough = next - 1
					}
					for offset := next; offset < end; offset++ {
						d := s.states[deliveryKey(sub.Id, uint32(p), offset)]
						if d != nil && d.State == pb.DeliveryState_COMPLETED {
							stat.CompletedOutOfOrder++
							continue
						}
						stat.Pending++
						if stat.OldestPendingAtMs == 0 {
							msg, err := s.read(ctx, topic.Name, uint32(p), offset)
							if err != nil {
								return bad(pb.ErrorCode_MQ_HISTORY_LOST, err.Error())
							}
							stat.OldestPendingAtMs = msg.CreatedAtMs
						}
						if d != nil {
							switch d.State {
							case pb.DeliveryState_INFLIGHT:
								stat.Inflight++
							case pb.DeliveryState_RETRY:
								stat.Retry++
							case pb.DeliveryState_BLOCKED:
								stat.Blocked++
							}
						}
					}
				}
				out.Partitions = append(out.Partitions, stat)
			}
		}
	case "GetOperation":
		op, err := s.operation(req.OperationId)
		if err != nil {
			return failure(rpcerror.SystemError, err.Error()), nil
		}
		if op == nil {
			return bad(pb.ErrorCode_MQ_NOT_FOUND, "operation not found")
		}
		out.Operations = []*pb.Operation{s.operationView(op)}
	case "ListOperations", "ListAdminOperations":
		ops := append([]*pb.Operation(nil), s.catalog.Operations...)
		rows := s.engine.entries("operation/")
		for _, row := range rows {
			op := new(pb.Operation)
			if err := proto.Unmarshal(row.Value, op); err != nil {
				return failure(rpcerror.SystemError, err.Error()), nil
			}
			ops = append(ops, op)
		}
		sort.Slice(ops, func(i, j int) bool { return ops[i].Id < ops[j].Id })
		for _, op := range ops {
			if op.Id > req.PageToken {
				if len(out.Operations) == limit {
					out.NextPageToken = out.Operations[len(out.Operations)-1].Id
					break
				}
				out.Operations = append(out.Operations, s.operationView(op))
			}
		}
	default:
		return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "unknown query")
	}
	return out, nil
}
