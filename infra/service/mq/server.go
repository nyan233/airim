package main

import (
	"context"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/hex"
	"errors"
	"fmt"
	"hash/fnv"
	"log/slog"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"sync"
	"time"

	"github.com/gofrs/flock"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

const maxMessageBytes = 1 << 20

var validName = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$`)
var validService = regexp.MustCompile(`^[A-Za-z_][A-Za-z0-9_-]{0,62}$`)
var validMethod = regexp.MustCompile(`^[A-Z][A-Za-z0-9_]{0,127}$`)

type catalogStore interface {
	Load(context.Context) (*pb.Catalog, uint64, error)
	Save(context.Context, *pb.Catalog, uint64) (uint64, error)
	Claim(context.Context, string) error
}
type logPartition struct {
	next uint64
}
type Server struct {
	mu              sync.Mutex
	engine          *diskEngine
	lock            *flock.Flock
	dir, nodeID     string
	catalog         *pb.Catalog
	version, epoch  uint64
	store           catalogStore
	logs            map[string][]*logPartition
	indexes         map[string]*pb.PublishIndex
	states          map[string]*pb.Delivery
	finished        map[string]bool
	cursorCache     map[string]uint64
	bytes           map[string]uint64
	ready, draining bool
	fatal           error
	inflight        int
	workers         sync.WaitGroup
	closeOnce       sync.Once
	closeErr        error
	stop            context.CancelFunc
	deliver         func(context.Context, string, string, *pb.DeliveryRequest) (*pb.DeliveryResponse, error)
}

func openServer(ctx context.Context, dir, nodeID string, store catalogStore) (_ *Server, err error) {
	if err := os.MkdirAll(dir, 0700); err != nil {
		return nil, err
	}
	lock := flock.New(filepath.Join(dir, "mq.lock"))
	locked, err := lock.TryLock()
	if err != nil || !locked {
		return nil, fmt.Errorf("mq data directory already in use: %v", err)
	}
	s := &Server{dir: dir, nodeID: nodeID, lock: lock, store: store, logs: map[string][]*logPartition{}, indexes: map[string]*pb.PublishIndex{}, states: map[string]*pb.Delivery{}, cursorCache: map[string]uint64{}, bytes: map[string]uint64{}}
	s.finished = map[string]bool{}
	defer func() {
		if err != nil {
			_ = s.Close()
		}
	}()
	identity, err := openIdentity(dir)
	if err != nil {
		return nil, err
	}
	if err = store.Claim(ctx, hex.EncodeToString(identity)); err != nil {
		return nil, err
	}
	s.catalog, s.version, err = store.Load(ctx)
	if err != nil {
		return nil, err
	}
	if err = validateCatalog(s.catalog); err != nil {
		return nil, err
	}
	s.engine, err = openDiskEngine(ctx, filepath.Join(dir, "engine"))
	if err != nil {
		return nil, err
	}
	var epoch pb.EpochRecord
	if err = s.load(ctx, "epoch", &epoch); err != nil {
		return nil, err
	}
	s.epoch = epoch.OwnerEpoch + 1
	if err = s.save(ctx, "epoch", &pb.EpochRecord{OwnerEpoch: s.epoch}); err != nil {
		return nil, err
	}
	if err = s.recover(ctx); err != nil {
		return nil, err
	}
	s.deliver = func(ctx context.Context, service, method string, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		reply := new(pb.DeliveryResponse)
		err := rpc.Call(ctx, "", service, method, req, reply)
		return reply, err
	}
	return s, nil
}
func (s *Server) Close() error {
	s.closeOnce.Do(func() { s.closeErr = s.close() })
	return s.closeErr
}
func (s *Server) close() error {
	s.mu.Lock()
	s.draining = true
	s.ready = false
	s.mu.Unlock()
	s.workers.Wait()
	var result error
	if s.engine != nil {
		result = errors.Join(result, s.engine.Close())
	}
	if s.lock != nil {
		result = errors.Join(result, s.lock.Unlock())
	}
	return result
}
func status[Code ~int32](code Code, message string) *pb.Status {
	return &pb.Status{Source: "mq", Code: int32(code), Message: message}
}
func failure[Code ~int32](code Code, text string) *pb.AdminResponse {
	return &pb.AdminResponse{Status: status(code, text)}
}
func (s *Server) failStorage(err error) {
	s.fatal = err
	s.ready = false
	slog.Error("mq storage failure", "error", err)
}
func keyName(value string) string {
	hash := sha256.Sum256([]byte(value))
	return hex.EncodeToString(hash[:])
}
func partitionKey(sub string, partition uint32) string {
	return fmt.Sprintf("%s/%010d", keyName(sub), partition)
}
func deliveryKey(sub string, partition uint32, offset uint64) string {
	return fmt.Sprintf("delivery/%s/%020d", partitionKey(sub, partition), offset)
}
func (s *Server) topic(name string) *pb.Topic {
	for _, t := range s.catalog.Topics {
		if t.Name == name {
			return t
		}
	}
	return nil
}
func (s *Server) subscription(id string) *pb.Subscription {
	for _, sub := range s.catalog.Subscriptions {
		if sub.Id == id {
			return sub
		}
	}
	return nil
}
func headersFrom(ctx context.Context) []*pb.HeaderKeyValue {
	var result []*pb.HeaderKeyValue
	for _, header := range rpc.SnapshotHeaders(ctx) {
		if header.Key != "airim-deadline" {
			result = append(result, &pb.HeaderKeyValue{Key: header.Key, Value: header.Value})
		}
	}
	return result
}
func restore(ctx context.Context, headers []*pb.HeaderKeyValue) (context.Context, error) {
	values := make([]rpc.HeaderValue, 0, len(headers))
	for _, header := range headers {
		if header == nil {
			return nil, errors.New("nil header")
		}
		values = append(values, rpc.HeaderValue{Key: header.Key, Value: header.Value})
	}
	return rpc.RestoreHeaders(ctx, values)
}
func messageHash(msg *pb.Message) []byte {
	copy := proto.Clone(msg).(*pb.Message)
	copy.Headers = nil
	copy.CreatedAtMs = 0
	data, _ := proto.MarshalOptions{Deterministic: true}.Marshal(copy)
	hash := sha256.Sum256(data)
	return hash[:]
}
func (s *Server) Publish(ctx context.Context, req *pb.PublishRequest) (*pb.PublishResponse, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	bad := func(code pb.ErrorCode, text string) (*pb.PublishResponse, error) {
		return &pb.PublishResponse{Status: status(code, text)}, nil
	}
	msg := req.GetMessage()
	if msg == nil || !validName.MatchString(msg.EventId) || !validName.MatchString(msg.Topic) || len(msg.PartitionKey) > 1024 || proto.Size(msg) > maxMessageBytes {
		return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "invalid message or message exceeds 1 MiB")
	}
	topic := s.topic(msg.Topic)
	if topic == nil {
		return bad(pb.ErrorCode_MQ_NOT_FOUND, "topic not found")
	}
	hash := messageHash(msg)
	indexKey := msg.Topic + "/" + msg.EventId
	if existing := s.indexes[indexKey]; existing != nil {
		if subtle.ConstantTimeCompare(existing.Hash, hash) != 1 {
			return bad(pb.ErrorCode_MQ_VERSION_CONFLICT, "event_id already has different content")
		}
		return &pb.PublishResponse{Location: proto.Clone(existing.Location).(*pb.Location), Duplicate: true}, nil
	}
	if !s.ready || s.draining || s.fatal != nil {
		return bad(pb.ErrorCode_MQ_BUSY, "mq is not ready or is draining")
	}
	if topic.PublishPaused {
		return bad(pb.ErrorCode_MQ_PAUSED, "topic publication is paused")
	}
	msg = proto.Clone(msg).(*pb.Message)
	msg.Headers = headersFrom(ctx)
	if _, err := restore(context.Background(), msg.Headers); err != nil {
		return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, err.Error())
	}
	if msg.CreatedAtMs == 0 {
		msg.CreatedAtMs = time.Now().UnixMilli()
	}
	data, err := proto.Marshal(msg)
	if err != nil || len(data) > maxMessageBytes {
		return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "invalid or oversized message")
	}
	if s.bytes[msg.Topic]+uint64(len(data)) > topic.MaxBytes {
		return bad(pb.ErrorCode_MQ_CAPACITY_EXCEEDED, "topic capacity reached")
	}
	partition := uint32(0)
	if topic.Partitions > 1 {
		if msg.PartitionKey == "" {
			return bad(pb.ErrorCode_MQ_INVALID_ARGUMENT, "partition_key required for partitioned topic")
		}
		h := fnv.New32a()
		_, _ = h.Write([]byte(msg.PartitionKey))
		partition = h.Sum32() % topic.Partitions
	}
	part := s.logs[msg.Topic][partition]
	offset, err := s.engine.append(context.Background(), msg.Topic, partition, data)
	if err != nil {
		s.failStorage(err)
		return &pb.PublishResponse{Status: status(rpcerror.SystemError, err.Error())}, nil
	}
	location := &pb.Location{Topic: msg.Topic, Partition: partition, Offset: offset}
	index := &pb.PublishIndex{Hash: hash, Location: location}
	part.next = offset + 1
	s.indexes[indexKey] = index
	s.bytes[msg.Topic] += uint64(len(data))
	return &pb.PublishResponse{Location: location}, nil
}
func (s *Server) PublishBatch(ctx context.Context, req *pb.PublishBatchRequest) (*pb.PublishBatchResponse, error) {
	result := new(pb.PublishBatchResponse)
	if len(req.GetMessages()) > 100 {
		return &pb.PublishBatchResponse{Status: status(pb.ErrorCode_MQ_INVALID_ARGUMENT, "batch exceeds 100 messages")}, nil
	}
	for _, msg := range req.GetMessages() {
		reply, _ := s.Publish(ctx, &pb.PublishRequest{Message: msg})
		result.Results = append(result.Results, reply)
	}
	return result, nil
}
func validateTopic(t *pb.Topic) error {
	if t == nil || !validName.MatchString(t.Name) || t.Partitions == 0 || t.Partitions > 64 || (t.Mode != pb.DeliveryMode_ORDERED && t.Mode != pb.DeliveryMode_CONCURRENT) || t.MaxInflightPerPartition == 0 || t.MaxInflightPerPartition > 64 || (t.Mode == pb.DeliveryMode_ORDERED && t.MaxInflightPerPartition != 1) || t.MaxBytes == 0 {
		return errors.New("invalid topic, mode, partitions, capacity or concurrency")
	}
	return nil
}
func validateSubscription(sub *pb.Subscription, topic *pb.Topic) error {
	if sub == nil || topic == nil || !validName.MatchString(sub.Id) || sub.Topic != topic.Name || !validService.MatchString(sub.TargetService) || !validMethod.MatchString(sub.TargetMethod) || sub.TargetService == "mq" || sub.TimeoutMs == 0 || sub.TimeoutMs > 60000 || sub.RetryIntervalMs < 10 || sub.RetryIntervalMs > 3600000 {
		return errors.New("invalid subscription, target, timeout or retry interval")
	}
	seen := map[uint32]bool{}
	for _, part := range sub.PausedPartitions {
		if part >= topic.Partitions || seen[part] {
			return errors.New("invalid paused partition")
		}
		seen[part] = true
	}
	seen = map[uint32]bool{}
	for _, r := range sub.ReplayRanges {
		if r == nil || r.Partition >= topic.Partitions || r.StartOffset > r.EndOffset || seen[r.Partition] {
			return errors.New("invalid replay range")
		}
		seen[r.Partition] = true
	}
	return nil
}
func validateCatalog(c *pb.Catalog) error {
	if c == nil {
		return errors.New("missing catalog")
	}
	seen := map[string]*pb.Topic{}
	for _, t := range c.Topics {
		if err := validateTopic(t); err != nil {
			return err
		}
		if seen[t.Name] != nil {
			return errors.New("duplicate topic")
		}
		seen[t.Name] = t
	}
	subs := map[string]bool{}
	for _, sub := range c.Subscriptions {
		if err := validateSubscription(sub, seen[sub.GetTopic()]); err != nil {
			return err
		}
		if subs[sub.Id] {
			return errors.New("duplicate subscription")
		}
		subs[sub.Id] = true
	}
	return nil
}
func sortedTopics(c *pb.Catalog) {
	sort.Slice(c.Topics, func(i, j int) bool { return c.Topics[i].Name < c.Topics[j].Name })
	sort.Slice(c.Subscriptions, func(i, j int) bool { return c.Subscriptions[i].Id < c.Subscriptions[j].Id })
}
