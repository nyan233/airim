package main

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/nyan233/airim/infra/internal/nsqd"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

func deliveryEntries(items []*pb.Delivery) ([]*pb.StateEntry, error) {
	entries := make([]*pb.StateEntry, 0, len(items)+1)
	for _, d := range items {
		data, err := proto.Marshal(d)
		if err != nil {
			return nil, err
		}
		entries = append(entries, &pb.StateEntry{Key: deliveryKey(d.SubscriptionId, d.Location.Partition, d.Location.Offset), Value: data})
	}
	return entries, nil
}

// Read the selected frames once. The same NSQ head ID reserves and releases
// the physical in-flight slot. Logical ordering is enforced by flow.lanes.
func (s *Server) beginJob(job *deliveryJob) (*pb.DeliveryBatchRequest, nsqd.MessageID, error) {
	q := job.part.queue
	records, err := q.ReadMessages(job.offsets)
	if err != nil {
		return nil, nsqd.MessageID{}, err
	}
	req := new(pb.DeliveryBatchRequest)
	for i, record := range records {
		m := new(pb.Message)
		if err := proto.Unmarshal(record.Body, m); err != nil {
			return nil, nsqd.MessageID{}, err
		}
		d := job.items[i]
		req.Items = append(req.Items, &pb.DeliveryRequest{Message: m, SubscriptionId: job.sub.Id, Partition: job.partition, Offset: record.Offset, Attempt: d.Attempts, OwnerEpoch: d.OwnerEpoch})
	}
	head := records[0]
	job.channel = q.GetChannel(job.sub.Id)
	s.mu.Lock()
	for i, d := range job.items {
		d.EventId = req.Items[i].Message.EventId
	}
	start, _ := s.bounds(job.sub, job.partition)
	next := max(start, s.cursorCache[job.flow.key])
	err = job.channel.StartInFlightTimeout(head, int64(s.epoch), time.Duration(job.sub.TimeoutMs)*time.Millisecond, next, false, maxActiveRPCs)
	s.mu.Unlock()
	if err != nil {
		return nil, head.ID, err
	}
	if !job.async {
		// A strict subscriber on a buffered topic still requires recoverable
		// payloads before any attempt is journalled.
		if err = q.Sync(); err != nil {
			return nil, head.ID, err
		}
		entries, err := deliveryEntries(job.items)
		if err != nil {
			return nil, head.ID, err
		}
		if err = s.commit(&commitRequest{batch: &pb.StateBatch{Updates: entries}}); err != nil {
			return nil, head.ID, err
		}
	}
	return req, head.ID, nil
}

func (s *Server) callConsumer(worker context.Context, sub *pb.Subscription, req *pb.DeliveryBatchRequest) ([]*pb.DeliveryResponse, error) {
	ctx := context.WithoutCancel(worker)
	if sub.BatchSize < 2 {
		origin, err := restore(ctx, req.Items[0].Message.Headers)
		if err != nil {
			return nil, err
		}
		ctx, cancel := context.WithTimeout(origin, time.Duration(sub.TimeoutMs)*time.Millisecond)
		defer cancel()
		r, err := s.deliver(ctx, sub.TargetService, sub.TargetMethod, req.Items[0])
		return []*pb.DeliveryResponse{r}, err
	}
	// No identity from an individual event applies to a multi-user callback.
	ctx, cancel := context.WithTimeout(ctx, time.Duration(sub.TimeoutMs)*time.Millisecond)
	defer cancel()
	reply, err := s.deliverBatch(ctx, sub.TargetService, sub.TargetMethod, req)
	if err != nil {
		return nil, err
	}
	if reply.GetStatus() == nil || reply.Status.Code == 0 && len(reply.Results) != len(req.Items) {
		return nil, errors.New("incomplete batch response")
	}
	if reply.Status.Code != 0 {
		results := make([]*pb.DeliveryResponse, len(req.Items))
		for i := range results {
			results[i] = &pb.DeliveryResponse{Status: reply.Status}
		}
		return results, nil
	}
	return reply.Results, nil
}

func (s *Server) runDelivery(worker context.Context, job *deliveryJob) {
	defer s.workers.Done()
	req, id, err := s.beginJob(job)
	if err != nil {
		s.abortJob(err)
		return
	}
	started := time.Now()
	results, callErr := s.callConsumer(worker, job.sub, req)
	for i, d := range job.items {
		var r *pb.DeliveryResponse
		if callErr == nil {
			r = results[i]
		}
		d = proto.Clone(d).(*pb.Delivery)
		setOutcome(job.sub, d, r, callErr)
		if len(d.LastError.GetSource()) > 128 {
			d.LastError.Source = job.sub.TargetService
		}
		if len(d.LastError.GetMessage()) > 1024 {
			d.LastError.Message = "consumer error (detail exceeded 1024 bytes)"
		}
		job.items[i] = d
	}
	if err = s.finishJob(job, id); err != nil {
		s.abortJob(err)
		return
	}
	batchID := ""
	if job.sub.BatchSize > 1 {
		head := job.items[0]
		batchID = fmt.Sprintf("%s/%d/%d/%d/%d", job.sub.Id, head.OwnerEpoch, head.Location.Partition, head.Location.Offset, head.Attempts)
	}
	for i, d := range job.items {
		logDelivery(job.sub, req.Items[i].Message, d, started, batchID)
	}
}

func (s *Server) abortJob(err error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.inflight--
	s.failStorage(err)
}

func (s *Server) finishJob(job *deliveryJob, id nsqd.MessageID) error {
	if !job.async {
		entries, err := deliveryEntries(job.items)
		if err != nil {
			return err
		}
		return s.commit(&commitRequest{batch: &pb.StateBatch{Updates: entries}, job: job, id: id})
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	next := s.completedThrough(job, s.cursorCache[job.flow.key], make(map[string]*pb.Delivery, len(job.items)))
	return s.applyOutcome(job, id, next)
}

// Compute the contiguous prefix using both previously accepted outcomes and
// earlier replies in the same journal group. Caller holds s.mu.
func (s *Server) completedThrough(job *deliveryJob, previous uint64, pending map[string]*pb.Delivery) uint64 {
	for _, d := range job.items {
		pending[stateKey(job.flow.key, d.Location.Offset)] = d
	}
	start, end := s.bounds(job.sub, job.partition)
	next := max(start, previous)
	for next < end {
		key := stateKey(job.flow.key, next)
		d := pending[key]
		if d == nil {
			d = s.states[key]
		}
		if d.GetState() != pb.DeliveryState_COMPLETED {
			break
		}
		next++
	}
	return next
}

// Only the journal goroutine applies strict outcomes. Buffered outcomes can
// be applied immediately. A drained subscription is required to switch modes.
func (s *Server) applyOutcome(job *deliveryJob, id nsqd.MessageID, next uint64) error {
	f, sub, p := job.flow, job.sub, job.partition
	start, _ := s.bounds(sub, p)
	from := max(s.cursorCache[f.key], start)
	if err := job.channel.FinishMessage(int64(s.epoch), id, next, nil); err != nil {
		return err
	}
	if job.async {
		s.markProgress(job, next)
	}
	for _, d := range job.items {
		s.states[stateKey(f.key, d.Location.Offset)] = d
	}
	s.releaseCompleted(sub, p, from, next)
	s.cursorCache[f.key] = next
	s.finishFlow(job)
	if err := s.completeOperations(); err != nil {
		return err
	}
	s.inflight--
	s.signal()
	return nil
}
