package main

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

// Wake-ups are coalesced. Only the persistence and cleanup clocks run
// periodically; subscription scheduling sleeps until work or a retry is due.
func (s *Server) signal() {
	select {
	case s.wake <- struct{}{}:
	default:
	}
}

func (s *Server) start(ctx context.Context) <-chan struct{} {
	done := make(chan struct{})
	flushed := make(chan struct{})
	go func() {
		defer close(flushed)
		syncTick := time.NewTicker(100 * time.Millisecond)
		defer syncTick.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-syncTick.C:
				if err := s.flushAsync(); err != nil {
					s.mu.Lock()
					s.failStorage(err)
					s.mu.Unlock()
					return
				}
			}
		}
	}()
	go func() {
		defer close(done)
		defer func() { <-flushed }()
		gc := time.NewTicker(5 * time.Second)
		defer gc.Stop()
		retry := time.NewTimer(0)
		defer retry.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case now := <-gc.C:
				s.maintain(now)
				continue
			case <-s.wake:
				// Allow arrivals from adjacent publish RPCs to share one callback.
				time.Sleep(2 * time.Millisecond)
			case <-retry.C:
			}
			retry.Stop()
			if next := s.schedule(ctx); !next.IsZero() {
				retry.Reset(time.Until(next))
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
	part := s.logs[sub.Topic][partition]
	end := part.next
	if len(sub.ReplayRanges) == 0 {
		return part.base, end
	}
	for _, r := range sub.ReplayRanges {
		if r.Partition == partition {
			stop := min(end, r.EndOffset+1)
			return min(stop, max(r.StartOffset, part.base)), stop
		}
	}
	return end, end
}
func (s *Server) releaseCompleted(sub *pb.Subscription, p uint32, from, to uint64) {
	if from == to {
		return
	}
	key := partitionKey(sub.Id, p)
	for offset := from; offset < to; offset++ {
		delete(s.states, stateKey(key, offset))
	}
}

func (s *Server) beginDrain() { s.mu.Lock(); s.draining = true; s.ready = false; s.mu.Unlock() }
func (s *Server) drain(ctx context.Context) error {
	s.beginDrain()
	ticker := time.NewTicker(10 * time.Millisecond)
	defer ticker.Stop()
	for {
		s.mu.Lock()
		active := s.inflight + len(s.publishing)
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

func setOutcome(sub *pb.Subscription, delivery *pb.Delivery, reply *pb.DeliveryResponse, err error) {
	delivery.State = pb.DeliveryState_BLOCKED
	if err != nil {
		// A network error can hide an already-running consumer. Do not start a
		// later ordered call unless the subscriber opted into replay.
		delivery.LastError = status(pb.ErrorCode_MQ_BUSY, "RPC result unknown: "+err.Error())
		var discovery *rpc.DiscoveryError
		if sub.RetryUnknown || errors.Is(err, rpc.ErrNoNodes) || errors.As(err, &discovery) {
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
}
