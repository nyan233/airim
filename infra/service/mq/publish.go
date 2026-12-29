package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"errors"
	"time"

	"github.com/nyan233/airim/infra/internal/nsqd"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

const (
	maxQueuedWrites = 2048
	maxQueuedBytes  = 8 << 20
	batchWriteCount = 256
	batchWriteBytes = 512 << 10
	collectWrites   = 2 * time.Millisecond
)

type publicationKey struct {
	topic string
	event [32]byte
}
type publication struct {
	key       publicationKey
	message   *pb.Message
	wire      *nsqd.Message
	partition uint32
	syncNow   bool
	done      chan struct{}
	result    *pb.PublishResponse
}

type receipt struct {
	pub       *publication
	duplicate bool
	result    *pb.PublishResponse
}

func rejected(code pb.ErrorCode, why string) receipt {
	return receipt{result: &pb.PublishResponse{Status: status(code, why)}}
}
func (r receipt) wait(ctx context.Context) *pb.PublishResponse {
	if r.result != nil {
		return r.result
	}
	select {
	case <-r.pub.done:
		out := proto.Clone(r.pub.result).(*pb.PublishResponse)
		out.Duplicate = r.duplicate && out.Location != nil
		return out
	case <-ctx.Done():
		// A writer that already owns the record must finish. A retry with the
		// original event ID joins that write or recovers the committed location.
		return rejected(pb.ErrorCode_MQ_BUSY, "publication outcome unknown").result
	}
}

func (s *Server) Publish(ctx context.Context, req *pb.PublishRequest) (*pb.PublishResponse, error) {
	start := time.Now()
	msg := req.GetMessage()
	r := s.enqueue(ctx, msg)
	out := r.wait(ctx)
	logPublish(ctx, msg, out, start)
	return out, nil
}

func (s *Server) PublishBatch(ctx context.Context, req *pb.PublishBatchRequest) (*pb.PublishBatchResponse, error) {
	if len(req.GetMessages()) > 100 {
		return &pb.PublishBatchResponse{Status: status(pb.ErrorCode_MQ_INVALID_ARGUMENT, "batch exceeds 100 messages")}, nil
	}
	start := time.Now()
	// Submit the complete request before waiting for any physical writer.
	receipts := make([]receipt, len(req.GetMessages()))
	for i, msg := range req.GetMessages() {
		// A transactional outbox may batch events from unrelated requests.
		// Restore each snapshot separately, filtering identities and deadlines.
		origin := ctx
		if len(msg.GetHeaders()) != 0 {
			var err error
			origin, err = restore(ctx, msg.Headers)
			if err != nil {
				receipts[i] = rejected(pb.ErrorCode_MQ_INVALID_ARGUMENT, "invalid message headers")
				continue
			}
		}
		receipts[i] = s.enqueue(origin, msg)
	}
	out := &pb.PublishBatchResponse{Results: make([]*pb.PublishResponse, len(receipts))}
	for i, r := range receipts {
		out.Results[i] = r.wait(ctx)
		logPublish(ctx, req.Messages[i], out.Results[i], start)
	}
	return out, nil
}

func (s *Server) enqueue(ctx context.Context, msg *pb.Message) receipt {
	if msg == nil || !validName.MatchString(msg.EventId) || !validName.MatchString(msg.Topic) || len(msg.PartitionKey) > 1024 || proto.Size(msg) > maxMessageBytes {
		return rejected(pb.ErrorCode_MQ_INVALID_ARGUMENT, "invalid message or message exceeds 1 MiB")
	}
	if ctx.Err() != nil {
		return rejected(pb.ErrorCode_MQ_BUSY, "request cancelled")
	}
	msg = proto.Clone(msg).(*pb.Message)
	msg.Headers = headersFrom(ctx)
	if _, err := restore(context.Background(), msg.Headers); err != nil {
		return rejected(pb.ErrorCode_MQ_INVALID_ARGUMENT, err.Error())
	}
	if msg.CreatedAtMs == 0 {
		msg.CreatedAtMs = time.Now().UnixMilli()
	}
	data, err := proto.Marshal(msg)
	if err != nil || len(data) > maxMessageBytes {
		return rejected(pb.ErrorCode_MQ_INVALID_ARGUMENT, "invalid or oversized message")
	}
	wire, err := newQueueMessage(data)
	if err != nil {
		return receipt{result: &pb.PublishResponse{Status: status(rpcerror.SystemError, err.Error())}}
	}
	key := publicationKey{msg.Topic, sha256.Sum256([]byte(msg.EventId))}

	s.mu.Lock()
	defer s.mu.Unlock()
	t := s.topic(msg.Topic)
	if t == nil {
		return rejected(pb.ErrorCode_MQ_NOT_FOUND, "topic not found")
	}
	if prev := s.publishing[key]; prev != nil {
		if !bytes.Equal(messageHash(prev.message), messageHash(msg)) {
			return rejected(pb.ErrorCode_MQ_VERSION_CONFLICT, "event_id already has different content")
		}
		return receipt{pub: prev, duplicate: true}
	}
	if existing, ok := s.indexes[msg.Topic][key.event]; ok {
		part := s.logs[msg.Topic][existing.partition]
		s.mu.Unlock()
		result := checkDuplicate(part.queue, existing, msg)
		s.mu.Lock()
		if existing.offset < part.base {
			return rejected(pb.ErrorCode_MQ_BUSY, "deduplication history expired while checking event")
		}
		return result
	}
	if !s.ready || s.draining || s.fatal != nil {
		return rejected(pb.ErrorCode_MQ_BUSY, "mq is not ready or is draining")
	}
	if t.PublishPaused {
		return rejected(pb.ErrorCode_MQ_PAUSED, "topic publication is paused")
	}
	if s.bytes[msg.Topic]+s.reserved[msg.Topic]+uint64(len(data)) > t.MaxBytes {
		return rejected(pb.ErrorCode_MQ_CAPACITY_EXCEEDED, "topic capacity reached")
	}
	// Modulo chooses storage only. Ordering always compares all 64 bits.
	p := uint32(msg.Hash % uint64(t.Partitions))
	part := s.logs[msg.Topic][p]
	if part.writes == nil {
		part.writes = make(chan *publication, maxQueuedWrites)
		s.writers.Add(1)
		go s.writeLoop(part)
	}
	if part.buffered+len(data) > maxQueuedBytes || part.pending >= maxQueuedWrites {
		return rejected(pb.ErrorCode_MQ_BUSY, "partition write buffer full")
	}
	pub := &publication{key: key, message: msg, wire: wire, partition: p, syncNow: t.SyncMode == pb.SyncMode_SYNC, done: make(chan struct{})}
	s.reserved[msg.Topic] += uint64(len(data))
	part.buffered += len(data)
	part.pending++
	s.publishing[key] = pub
	part.writes <- pub
	return receipt{pub: pub}
}

func checkDuplicate(queue *nsqd.Topic, existing publishLocation, msg *pb.Message) receipt {
	record, err := queue.ReadMessage(existing.offset)
	old := new(pb.Message)
	if err == nil {
		err = proto.Unmarshal(record.Body, old)
	}
	if err != nil {
		return receipt{result: &pb.PublishResponse{Status: status(rpcerror.SystemError, err.Error())}}
	}
	out := &pb.PublishResponse{Location: &pb.Location{Topic: msg.Topic, Partition: existing.partition, Offset: existing.offset}, Duplicate: true}
	if !bytes.Equal(messageHash(old), messageHash(msg)) {
		// Preserve the conflict. The original immutable record already exists
		// at this location, unlike a conflict with an uncommitted publication.
		out.Status = status(pb.ErrorCode_MQ_VERSION_CONFLICT, "event_id already has different content")
	}
	return receipt{result: out}
}

func (s *Server) writeLoop(part *logPartition) {
	defer s.writers.Done()
	var carry *publication
	for {
		first := carry
		carry = nil
		if first == nil {
			first = <-part.writes
		}
		if first == nil {
			return
		}
		batch := []*publication{first}
		size := len(first.wire.Body)
		timer := time.NewTimer(collectWrites)
	collect:
		for len(batch) < batchWriteCount && size < batchWriteBytes {
			select {
			case p := <-part.writes:
				if p == nil {
					break collect
				}
				if size+len(p.wire.Body) > batchWriteBytes {
					carry = p
					break collect
				}
				batch = append(batch, p)
				size += len(p.wire.Body)
			case <-timer.C:
				break collect
			}
		}
		timer.Stop()
		s.appendPublications(part, batch)
	}
}

func (s *Server) appendPublications(part *logPartition, batch []*publication) {
	records := make([]*nsqd.Message, len(batch))
	syncNow := false
	for i, p := range batch {
		records[i] = p.wire
		syncNow = syncNow || p.syncNow
	}
	// Never hold the server lock across the append or its durability barrier.
	first, err := part.queue.PutMessages(records, syncNow)
	s.mu.Lock()
	defer s.mu.Unlock()
	if err == nil && first != part.next {
		err = errors.New("unexpected diskqueue tail")
	}
	if err != nil {
		s.failStorage(err)
	}
	for _, p := range batch {
		name := p.key.topic
		size := len(p.wire.Body)
		delete(s.publishing, p.key)
		part.buffered -= size
		part.pending--
		s.reserved[name] -= uint64(size)
		if err != nil {
			p.result = &pb.PublishResponse{Status: status(rpcerror.SystemError, err.Error())}
		} else {
			loc := &pb.Location{Topic: name, Partition: p.partition, Offset: part.next}
			part.records = append(part.records, recordInfo{p.message.Hash, uint32(size)})
			s.indexes[name][p.key.event] = publishLocation{partition: p.partition, offset: part.next, size: uint32(size)}
			part.next++
			s.bytes[name] += uint64(size)
			p.result = &pb.PublishResponse{Location: loc}
		}
		close(p.done)
	}
	part.lastAppend = time.Now()
	s.signal()
}
