package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

func (s *Server) signal() {
	select {
	case s.wake <- struct{}{}:
	default:
	}
}

func (s *Server) start(ctx context.Context) <-chan struct{} {
	done := make(chan struct{})
	go func() {
		defer close(done)
		tick := time.NewTicker(20 * time.Millisecond)
		defer tick.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-tick.C:
				s.schedule(ctx)
			}
		}
	}()
	return done
}
func paused(sub *pb.Subscription, partition uint32) bool {
	if sub.Paused {
		return true
	}
	for _, p := range sub.PausedPartitions {
		if p == partition {
			return true
		}
	}
	return false
}
func (s *Server) bounds(sub *pb.Subscription, partition uint32) (uint64, uint64) {
	end := s.logs[sub.Topic][partition].next
	if len(sub.ReplayRanges) == 0 {
		return 0, end
	}
	for _, r := range sub.ReplayRanges {
		if r.Partition == partition {
			return r.StartOffset, min(end, r.EndOffset+1)
		}
	}
	return end, end
}
func (s *Server) schedule(ctx context.Context) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if !s.ready || s.draining || s.fatal != nil {
		return
	}
	for _, sub := range s.catalog.Subscriptions {
		topic := s.topic(sub.Topic)
		for partition := uint32(0); partition < topic.Partitions; partition++ {
			if paused(sub, partition) {
				continue
			}
			start, end := s.bounds(sub, partition)
			start = max(start, s.cursorCache[partitionKey(sub.Id, partition)])
			active := uint32(0)
			for _, d := range s.states {
				if d.SubscriptionId == sub.Id && d.Location.Partition == partition && d.State == pb.DeliveryState_INFLIGHT {
					active++
				}
			}
			for offset := start; offset < end && active < topic.MaxInflightPerPartition && s.inflight < 128; offset++ {
				key := deliveryKey(sub.Id, partition, offset)
				current := s.states[key]
				if current != nil {
					if current.State == pb.DeliveryState_COMPLETED {
						continue
					}
					if current.State == pb.DeliveryState_INFLIGHT || current.State == pb.DeliveryState_BLOCKED || current.NextRetryAtMs > time.Now().UnixMilli() {
						if topic.Mode == pb.DeliveryMode_ORDERED {
							break
						}
						continue
					}
				}
				msg, err := s.read(ctx, sub.Topic, partition, offset)
				if err != nil {
					s.failStorage(err)
					return
				}
				delivery := &pb.Delivery{Location: &pb.Location{Topic: sub.Topic, Partition: partition, Offset: offset}, SubscriptionId: sub.Id, EventId: msg.EventId, State: pb.DeliveryState_INFLIGHT, Attempts: current.GetAttempts() + 1, OwnerEpoch: s.epoch}
				if err := s.engine.startAttempt(topic, sub, delivery, start); err != nil {
					s.failStorage(err)
					return
				}
				if err := s.save(context.Background(), key, delivery); err != nil {
					s.failStorage(err)
					return
				}
				s.states[key] = delivery
				s.inflight++
				active++
				s.workers.Add(1)
				go s.attempt(ctx, proto.Clone(sub).(*pb.Subscription), msg, proto.Clone(delivery).(*pb.Delivery))
				if topic.Mode == pb.DeliveryMode_ORDERED {
					break
				}
			}
		}
	}
}
func (s *Server) attempt(workerCtx context.Context, sub *pb.Subscription, msg *pb.Message, delivery *pb.Delivery) {
	defer s.workers.Done()
	// A queue attempt has its own deadline; original request cancellation does
	// not cancel committed work. Shutdown waits for these bounded attempts.
	ctx, err := restore(context.WithoutCancel(workerCtx), msg.Headers)
	var reply *pb.DeliveryResponse
	if err == nil {
		var cancel context.CancelFunc
		ctx, cancel = context.WithTimeout(ctx, time.Duration(sub.TimeoutMs)*time.Millisecond)
		defer cancel()
		reply, err = s.deliver(ctx, sub.TargetService, sub.TargetMethod, &pb.DeliveryRequest{Message: msg, SubscriptionId: sub.Id, Partition: delivery.Location.Partition, Offset: delivery.Location.Offset, Attempt: delivery.Attempts, OwnerEpoch: delivery.OwnerEpoch})
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	s.inflight--
	delivery.State = pb.DeliveryState_BLOCKED
	if err != nil {
		// A network error can hide an already-running consumer. Do not start a
		// later ordered call or automatically overlap an uncertain attempt.
		delivery.LastError = status(pb.ErrorCode_MQ_BUSY, "RPC result unknown; verify consumer before retry: "+err.Error())
		var discovery *rpc.DiscoveryError
		if errors.Is(err, rpc.ErrNoNodes) || errors.As(err, &discovery) {
			delivery.State = pb.DeliveryState_RETRY
		}
	} else if reply == nil || reply.Status == nil {
		delivery.LastError = status(pb.ErrorCode_MQ_INVALID_ARGUMENT, "consumer must return explicit delivery status")
	} else if reply.Status.Code == rpcerror.Success {
		delivery.State = pb.DeliveryState_COMPLETED
		delivery.LastError = nil
	} else {
		delivery.LastError = proto.Clone(reply.Status).(*pb.Status)
		if delivery.LastError.Source == "" {
			delivery.LastError.Source = sub.TargetService
		}
		if reply.Retryable && rpcerror.IsBusiness(reply.Status.Code) {
			delivery.State = pb.DeliveryState_RETRY
		}
	}
	if delivery.State == pb.DeliveryState_RETRY {
		if sub.MaxAttempts != 0 && delivery.Attempts >= sub.MaxAttempts {
			delivery.State = pb.DeliveryState_BLOCKED
		} else {
			delay := time.Duration(sub.RetryIntervalMs) * time.Millisecond
			shift := min(delivery.Attempts-1, uint32(6))
			delivery.NextRetryAtMs = time.Now().Add(min(delay*time.Duration(1<<shift), max(delay, time.Minute))).UnixMilli()
		}
	}
	key := deliveryKey(sub.Id, delivery.Location.Partition, delivery.Location.Offset)
	progressKey := partitionKey(sub.Id, delivery.Location.Partition)
	next := s.cursorCache[progressKey]
	start, end := s.bounds(sub, delivery.Location.Partition)
	next = max(next, start)
	if delivery.State == pb.DeliveryState_COMPLETED {
		for next < end {
			candidate := s.states[deliveryKey(sub.Id, delivery.Location.Partition, next)]
			if next == delivery.Location.Offset {
				candidate = delivery
			}
			if candidate == nil || candidate.State != pb.DeliveryState_COMPLETED {
				break
			}
			next++
		}
	}
	// Acknowledgement and contiguous cursor advancement share one durable
	// journal record. Channel ownership is released only after that commit.
	data, saveErr := proto.Marshal(delivery)
	if saveErr == nil {
		entries := []*pb.StateEntry{{Key: key, Value: data}}
		if next > s.cursorCache[progressKey] {
			entries = append(entries, cursorEntry(sub, delivery.Location.Partition, next))
		}
		saveErr = s.engine.finishAttempt(sub, delivery, next, entries...)
	}
	if saveErr != nil {
		s.failStorage(saveErr)
		return
	}
	s.states[key] = delivery
	s.cursorCache[progressKey] = next
	if err := s.completeOperations(); err != nil {
		s.failStorage(err)
		return
	}
	slog.LogAttrs(ctx, slog.LevelInfo, "mq delivery", slog.String("topic", msg.Topic), slog.String("subscription_id", sub.Id), slog.String("event_id", msg.EventId), slog.Uint64("offset", delivery.Location.Offset), slog.String("state", delivery.State.String()), slog.Uint64("attempt", uint64(delivery.Attempts)))
}
func (s *Server) beginDrain() { s.mu.Lock(); s.draining = true; s.ready = false; s.mu.Unlock() }
func (s *Server) drain(ctx context.Context) error {
	s.beginDrain()
	ticker := time.NewTicker(10 * time.Millisecond)
	defer ticker.Stop()
	for {
		s.mu.Lock()
		active := s.inflight
		s.mu.Unlock()
		if active == 0 {
			return nil
		}
		select {
		case <-ticker.C:
		case <-ctx.Done():
			return fmt.Errorf("mq drain: %w", ctx.Err())
		}
	}
}
