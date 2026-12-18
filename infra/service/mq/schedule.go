package main

import (
	"context"
	"time"

	"github.com/nyan233/airim/infra/internal/nsqd"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

const (
	maxActiveRPCs = 128
	prefetchCount = 4096
)

// One flow per subscription and physical log. An ordered lane contains only
// unfinished offsets of one full hash. There is no worker per user. Rebuild
// from the durable prefix and exceptional outcomes after reopening the log.
type flow struct {
	key     string
	loaded  uint64
	lanes   map[uint64][]logicalOffset
	ready   []uint64
	waiting map[uint64]bool
	active  int
}

// Lanes belong to the subscription. Older logs can contain messages without
// a hash on several physical partitions. They must all share lane zero.
type logicalOffset struct {
	flow   *flow
	offset uint64
}

func (s *Server) subscriptionFlow(sub *pb.Subscription, p uint32) *flow {
	parts := s.flows[sub.Id]
	if parts == nil {
		parts = make([]*flow, len(s.logs[sub.Topic]))
		lanes := make(map[uint64][]logicalOffset)
		for i := range parts {
			parts[i] = &flow{key: partitionKey(sub.Id, uint32(i)), lanes: lanes, waiting: make(map[uint64]bool)}
		}
		s.flows[sub.Id] = parts
	}
	return parts[p]
}

func (p *logPartition) info(off uint64) recordInfo { return p.records[off-p.base] }

// Scan each new offset once. In particular a blocked hash at the start of
// a segment does not make each wake-up rescan all later completed records.
func (s *Server) prefetch(f *flow, sub *pb.Subscription, p uint32, ordered bool) time.Time {
	part := s.logs[sub.Topic][p]
	start, end := s.bounds(sub, p)
	f.loaded = max(f.loaded, start, s.cursorCache[f.key])
	// Bound the ready queue even when callbacks drain slower than publishers.
	limit := min(end, f.loaded+uint64(max(0, prefetchCount-len(f.ready))))
	before := len(f.ready)
	for ; f.loaded < limit; f.loaded++ {
		off := f.loaded
		prev := s.states[stateKey(f.key, off)]
		if prev.GetState() == pb.DeliveryState_COMPLETED {
			continue
		}
		if ordered {
			hash := part.info(off).hash
			f.lanes[hash] = append(f.lanes[hash], logicalOffset{f, off})
			if len(f.lanes[hash]) > 1 {
				continue
			}
		}
		if prev != nil {
			f.waiting[off] = true
		} else {
			f.ready = append(f.ready, off)
		}
	}
	var earliest time.Time
	now := time.Now()
	for off := range f.waiting {
		prev := s.states[stateKey(f.key, off)]
		if prev.GetState() != pb.DeliveryState_RETRY {
			continue
		}
		due := time.UnixMilli(prev.NextRetryAtMs)
		if due.After(now) {
			if earliest.IsZero() || due.Before(earliest) {
				earliest = due
			}
			continue
		}
		delete(f.waiting, off)
		f.ready = append(f.ready, off)
	}
	// Put updates for the same recipient next to each other inside one
	// prefetch window. Never delay an already eligible batch to fill it.
	if !ordered && sub.BatchSize > 1 && len(f.ready)-before > int(sub.BatchSize) {
		groupHashes(f.ready[before:], part)
	}
	return earliest
}

// Preserve first appearance of each hash and order within each group.
// The concurrent mode permits a large group to span simultaneous callbacks.
func groupHashes(offsets []uint64, part *logPartition) {
	type group struct{ start, size int }
	groups := make(map[uint64]group, len(offsets))
	for _, off := range offsets {
		hash := part.info(off).hash
		g := groups[hash]
		g.size++
		groups[hash] = g
	}
	if len(groups) == len(offsets) || len(groups) == 1 {
		return
	}
	grouped := make([]uint64, len(offsets))
	next := 0
	for _, off := range offsets {
		hash := part.info(off).hash
		g := groups[hash]
		if g.size > 0 {
			g.start = next
			next += g.size
			g.size = 0
		}
		grouped[g.start] = off
		g.start++
		groups[hash] = g
	}
	copy(offsets, grouped)
}

func (s *Server) finishFlow(job *deliveryJob) {
	f, part, items, ordered := job.flow, job.part, job.items, job.ordered
	f.active--
	for _, d := range items {
		off := d.Location.Offset
		if d.State != pb.DeliveryState_COMPLETED {
			f.waiting[off] = true
			continue
		}
		if !ordered {
			continue
		}
		hash := part.info(off).hash
		tail := f.lanes[hash][1:]
		if len(tail) == 0 {
			delete(f.lanes, hash)
			continue
		}
		f.lanes[hash] = tail
		head := tail[0]
		if s.states[stateKey(head.flow.key, head.offset)] != nil {
			head.flow.waiting[head.offset] = true
		} else {
			head.flow.ready = append(head.flow.ready, head.offset)
		}
	}
}

func (s *Server) schedule(ctx context.Context) time.Time {
	s.mu.Lock()
	defer s.mu.Unlock()
	var next time.Time
	if !s.ready || s.draining || s.fatal != nil || ctx.Err() != nil {
		return next
	}
	for _, sub := range s.catalog.Subscriptions {
		topic := s.topic(sub.Topic)
		ordered := topic.Mode == pb.DeliveryMode_ORDERED
		for p := uint32(0); p < topic.Partitions; p++ {
			if paused(sub, p) {
				continue
			}
			f := s.subscriptionFlow(sub, p)
			limit := int(topic.MaxInflightPerPartition)
			// ORDERED limits *each hash* to one in flight, even when the physical
			// partition was created by an older version with max_inflight=1.
			if ordered {
				limit = maxActiveRPCs
			}
			if f.active >= limit || s.inflight >= maxActiveRPCs {
				continue
			}
			if due := s.prefetch(f, sub, p, ordered); !due.IsZero() && (next.IsZero() || due.Before(next)) {
				next = due
			}
			for len(f.ready) > 0 && f.active < limit && s.inflight < maxActiveRPCs {
				job := s.reserveJob(sub, topic, p, f)
				s.workers.Add(1)
				go s.runDelivery(ctx, job)
			}
			// The next hash may be behind a full page of blocked followers.
			// Keep scanning without waiting for that hash's RPC to return.
			if _, end := s.bounds(sub, p); f.loaded < end && f.active < limit && s.inflight < maxActiveRPCs {
				s.signal()
			}
		}
	}
	return next
}

type deliveryJob struct {
	flow           *flow
	part           *logPartition
	channel        *nsqd.Channel
	partition      uint32
	sub            *pb.Subscription
	ordered, async bool
	offsets        []uint64
	items          []*pb.Delivery
}

func (s *Server) reserveJob(sub *pb.Subscription, topic *pb.Topic, p uint32, f *flow) *deliveryJob {
	part := s.logs[topic.Name][p]
	job := &deliveryJob{flow: f, part: part, partition: p, sub: proto.Clone(sub).(*pb.Subscription), ordered: topic.Mode == pb.DeliveryMode_ORDERED, async: topic.SyncMode == pb.SyncMode_ASYNC && sub.RetryUnknown}
	size := 0
	for len(f.ready) > 0 && len(job.items) < max(1, int(sub.BatchSize)) {
		off := f.ready[0]
		// Each envelope adds subscription ID, offsets, attempt and epoch.
		size += int(part.info(off).size) + len(sub.Id) + 64
		if size > 2<<20 && len(job.items) > 0 {
			break
		}
		f.ready = f.ready[1:]
		key := stateKey(f.key, off)
		d := &pb.Delivery{Location: &pb.Location{Topic: sub.Topic, Partition: p, Offset: off}, SubscriptionId: sub.Id, State: pb.DeliveryState_INFLIGHT, Attempts: s.states[key].GetAttempts() + 1, OwnerEpoch: s.epoch}
		s.states[key] = d
		job.offsets = append(job.offsets, off)
		job.items = append(job.items, d)
	}
	if len(f.ready) == 0 {
		f.ready = nil
	}
	f.active++
	s.inflight++
	return job
}
