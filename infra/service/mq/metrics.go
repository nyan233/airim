package main

import (
	"context"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

func (s *Server) registerMetrics(ctx context.Context) {
	metrics.Register(ctx,
		metrics.Gauge("mq_ready", "Whether MQ is ready to accept work.", func() float64 {
			s.mu.Lock()
			defer s.mu.Unlock()
			return metrics.Bool(s.ready)
		}),
		metrics.Gauge("mq_deliveries_in_flight", "Active delivery attempts.", func() float64 {
			s.mu.Lock()
			defer s.mu.Unlock()
			return float64(s.inflight)
		}),
		metrics.Gauge("mq_blocked_subscription_partitions", "Subscription partitions with a blocked head delivery.", func() float64 {
			s.mu.Lock()
			defer s.mu.Unlock()
			var blocked float64
			for _, sub := range s.catalog.Subscriptions {
				for index := range s.logs[sub.Topic] {
					partition := uint32(index)
					start, end := s.bounds(sub, partition)
					offset := max(start, s.cursorCache[partitionKey(sub.Id, partition)])
					if offset < end && s.states[deliveryKey(sub.Id, partition, offset)].GetState() == pb.DeliveryState_BLOCKED {
						blocked++
					}
				}
			}
			return blocked
		}),
		metrics.Gauge("mq_subscription_cursor_lag_messages", "Sum of log tail minus committed cursor across subscriptions.", func() float64 {
			s.mu.Lock()
			defer s.mu.Unlock()
			var lag float64
			for _, sub := range s.catalog.Subscriptions {
				for index := range s.logs[sub.Topic] {
					partition := uint32(index)
					start, end := s.bounds(sub, partition)
					offset := max(start, s.cursorCache[partitionKey(sub.Id, partition)])
					if offset < end {
						lag += float64(end - offset)
					}
				}
			}
			return lag
		}),
		metrics.Gauge("mq_retained_messages", "Retained message identifiers.", func() float64 {
			s.mu.Lock()
			defer s.mu.Unlock()
			var count int
			for _, index := range s.indexes {
				count += len(index)
			}
			return float64(count)
		}),
		metrics.Gauge("mq_delivery_records", "Individual outcomes outside the completed prefix.", func() float64 {
			s.mu.Lock()
			defer s.mu.Unlock()
			return float64(len(s.states))
		}),
		metrics.Gauge("mq_journal_bytes", "Runtime journal payload since the latest checkpoint.", func() float64 {
			s.mu.Lock()
			defer s.mu.Unlock()
			size, _ := s.engine.journalStats()
			return float64(size)
		}),
		metrics.Gauge("mq_retained_payload_bytes", "Retained application message bytes, excluding disk metadata.", func() float64 {
			s.mu.Lock()
			defer s.mu.Unlock()
			var size float64
			for _, bytes := range s.bytes {
				size += float64(bytes)
			}
			return size
		}),
	)
}
