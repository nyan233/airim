package main

import (
	"time"

	"github.com/nyan233/airim/infra/internal/nsqd"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

type commitRequest struct {
	batch *pb.StateBatch
	job   *deliveryJob // nil for an attempt that has not run yet
	id    nsqd.MessageID
	next  uint64
	done  chan error
}

// Strict consumers wait outside s.mu. Independent subscriptions and storage
// partitions may share a single journal write without sharing a cursor.
func (s *Server) commit(req *commitRequest) error {
	req.done = make(chan error, 1)
	s.journal <- req
	return <-req.done
}
func (s *Server) commitLoop() {
	defer close(s.journalDone)
	for first := range s.journal {
		group := []*commitRequest{first}
		size := proto.Size(first.batch)
		timer := time.NewTimer(time.Millisecond)
	collect:
		for len(group) < 64 && size < batchWriteBytes {
			select {
			case r := <-s.journal:
				if r == nil {
					break collect
				}
				group = append(group, r)
				size += proto.Size(r.batch)
			case <-timer.C:
				break collect
			}
		}
		timer.Stop()
		s.commitGroup(group)
	}
}

// Project replies in journal order, including multiple hashes of one log.
// Keep attempts, each outcome and its cursor atomic across segment rotation.
// The disk write and sync run without holding the scheduler lock.
func (s *Server) commitGroup(group []*commitRequest) {
	batches := make([]*pb.StateBatch, len(group))
	pending := make(map[string]*pb.Delivery)
	cursors := make(map[*flow]uint64)
	s.mu.Lock()
	for i, r := range group {
		batches[i] = r.batch
		job := r.job
		if job == nil {
			continue
		}
		previous, ok := cursors[job.flow]
		if !ok {
			previous = s.cursorCache[job.flow.key]
		}
		r.next = s.completedThrough(job, previous, pending)
		if r.next > previous {
			r.batch.Updates = append(r.batch.Updates, cursorEntry(job.sub, job.partition, r.next))
		}
		cursors[job.flow] = r.next
	}
	s.mu.Unlock()
	err := s.engine.commit(batches)
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, r := range group {
		if err == nil && r.job != nil {
			err = s.applyOutcome(r.job, r.id, r.next)
		}
		r.done <- err
	}
}

type pendingProgress struct {
	sub       *pb.Subscription
	partition uint32
	cursor    uint64
	outcomes  map[uint64]*pb.Delivery
}

// Only idempotent subscriptions opt into possible replay after a crash.
// The in-memory prefix is authoritative for scheduling, never for deletion.
func (s *Server) markProgress(job *deliveryJob, next uint64) {
	key := job.flow.key
	p := s.dirty[key]
	if p == nil {
		p = &pendingProgress{sub: job.sub, partition: job.partition, outcomes: make(map[uint64]*pb.Delivery)}
		s.dirty[key] = p
	}
	p.cursor = next
	for _, d := range job.items {
		if d.Location.Offset >= next {
			p.outcomes[d.Location.Offset] = d
		}
	}
}

func (s *Server) flushAsync() error {
	s.flushMu.Lock()
	defer s.flushMu.Unlock()
	s.mu.Lock()
	dirty := s.dirty
	s.dirty = make(map[string]*pendingProgress)
	var logs []*nsqd.Topic
	for _, t := range s.catalog.Topics {
		if t.SyncMode != pb.SyncMode_ASYNC {
			continue
		}
		for _, p := range s.logs[t.Name] {
			logs = append(logs, p.queue)
		}
	}
	s.mu.Unlock()
	return s.persistProgress(logs, dirty)
}

// Called only for a paused and drained subscription under flushMu and mu.
// Settle its last buffered outcomes before switching to strict journalling.
func (s *Server) syncSubscription(sub *pb.Subscription) error {
	if !sub.RetryUnknown || s.topic(sub.Topic).SyncMode != pb.SyncMode_ASYNC {
		return nil
	}
	var logs []*nsqd.Topic
	dirty := make(map[string]*pendingProgress)
	for p, part := range s.logs[sub.Topic] {
		key := partitionKey(sub.Id, uint32(p))
		if pending := s.dirty[key]; pending != nil {
			logs = append(logs, part.queue)
			dirty[key] = pending
		}
	}
	if err := s.persistProgress(logs, dirty); err != nil {
		s.failStorage(err)
		return err
	}
	for key := range dirty {
		delete(s.dirty, key)
	}
	return nil
}

func (s *Server) persistProgress(logs []*nsqd.Topic, dirty map[string]*pendingProgress) error {
	// A cursor, retry or out-of-order ACK must never outlive its event.
	for _, q := range logs {
		if err := q.Sync(); err != nil {
			return err
		}
	}
	var batches []*pb.StateBatch
	current := new(pb.StateBatch)
	size := 0
	add := func(row *pb.StateEntry) {
		if size >= 1<<20 {
			batches = append(batches, current)
			current = new(pb.StateBatch)
			size = 0
		}
		current.Updates = append(current.Updates, row)
		size += proto.Size(row) + 6
	}
	for _, p := range dirty {
		for off, d := range p.outcomes {
			if off < p.cursor {
				continue
			}
			data, err := proto.Marshal(d)
			if err != nil {
				return err
			}
			add(&pb.StateEntry{Key: deliveryKey(p.sub.Id, p.partition, off), Value: data})
		}
		add(cursorEntry(p.sub, p.partition, p.cursor))
	}
	if len(current.Updates) > 0 {
		batches = append(batches, current)
	}
	return s.engine.commit(batches)
}
