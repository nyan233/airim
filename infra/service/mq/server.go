package main

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"log/slog"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"sync"
	"time"

	"github.com/gofrs/flock"
	"github.com/nyan233/airim/infra/internal/nsqd"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

const maxMessageBytes = 1 << 20

const maxSubscriptionTimeoutMS = uint32(time.Hour / time.Millisecond)

var validName = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$`)
var validService = regexp.MustCompile(`^[A-Za-z_][A-Za-z0-9_-]{0,62}$`)
var validMethod = regexp.MustCompile(`^[A-Z][A-Za-z0-9_]{0,127}$`)

type catalogStore interface {
	Load(context.Context) (*pb.Catalog, uint64, error)
	Save(context.Context, *pb.Catalog, uint64) (uint64, error)
	Claim(context.Context, string) error
}
type recordInfo struct {
	hash uint64
	size uint32
}
type logPartition struct {
	queue             *nsqd.Topic
	records           []recordInfo // indexed relative to base, also reconstructed on recovery
	writes            chan *publication
	buffered, pending int

	base, next uint64
	lastAppend time.Time
}
type publishLocation struct {
	offset          uint64
	partition, size uint32
}
type Server struct {
	mu              sync.Mutex
	publishing      map[publicationKey]*publication
	reserved        map[string]uint64
	writers         sync.WaitGroup
	wake            chan struct{}
	flows           map[string][]*flow
	journal         chan *commitRequest
	journalDone     chan struct{}
	dirty           map[string]*pendingProgress
	flushMu         sync.Mutex
	engine          *diskEngine
	lock            *flock.Flock
	dir, nodeID     string
	catalog         *pb.Catalog
	version, epoch  uint64
	store           catalogStore
	logs            map[string][]*logPartition
	indexes         map[string]map[[32]byte]publishLocation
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
	deliverBatch    func(context.Context, string, string, *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error)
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
	s := &Server{dir: dir, nodeID: nodeID, lock: lock, store: store, logs: map[string][]*logPartition{}, indexes: map[string]map[[32]byte]publishLocation{}, states: map[string]*pb.Delivery{}, cursorCache: map[string]uint64{}, bytes: map[string]uint64{}}
	s.finished = map[string]bool{}
	s.publishing = make(map[publicationKey]*publication)
	s.reserved = make(map[string]uint64)
	s.wake = make(chan struct{}, 1)
	s.flows = make(map[string][]*flow)
	s.dirty = make(map[string]*pendingProgress)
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
	s.journal = make(chan *commitRequest, 128)
	s.journalDone = make(chan struct{})
	go s.commitLoop()
	s.deliver = func(ctx context.Context, service, method string, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
		reply := new(pb.DeliveryResponse)
		err := rpc.Call(ctx, "", service, method, req, reply)
		return reply, err
	}
	s.deliverBatch = func(ctx context.Context, service, method string, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
		reply := new(pb.DeliveryBatchResponse)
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
	for _, parts := range s.logs {
		for _, part := range parts {
			if part.writes != nil {
				close(part.writes)
			}
		}
	}
	s.mu.Unlock()
	s.writers.Wait()
	s.workers.Wait()
	var result error
	if s.journal != nil {
		close(s.journal)
		<-s.journalDone
		result = s.flushAsync()
	}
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
	return stateKey(partitionKey(sub, partition), offset)
}
func stateKey(key string, offset uint64) string {
	return fmt.Sprintf("delivery/%s/%020d", key, offset)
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
func validateTopic(t *pb.Topic) error {
	if t == nil || !validName.MatchString(t.Name) || t.Partitions == 0 || t.Partitions > 64 || t.MaxBytes == 0 {
		return errors.New("invalid topic, partitions or capacity")
	}
	if t.SyncMode != pb.SyncMode_SYNC && t.SyncMode != pb.SyncMode_ASYNC {
		return errors.New("unknown topic sync mode")
	}
	switch t.Mode {
	case pb.DeliveryMode_ORDERED:
		if t.MaxInflightPerPartition != 1 {
			return errors.New("ordered delivery requires one in-flight event per hash")
		}
	case pb.DeliveryMode_CONCURRENT:
		if t.MaxInflightPerPartition == 0 || t.MaxInflightPerPartition > 64 {
			return errors.New("concurrent in-flight limit must be in 1..64")
		}
	default:
		return errors.New("unknown topic delivery mode")
	}
	return nil
}
func validateSubscription(sub *pb.Subscription, topic *pb.Topic) error {
	if sub == nil || topic == nil || !validName.MatchString(sub.Id) || sub.Topic != topic.Name || !validService.MatchString(sub.TargetService) || !validMethod.MatchString(sub.TargetMethod) || sub.TargetService == "mq" || sub.TimeoutMs == 0 || sub.TimeoutMs > maxSubscriptionTimeoutMS || sub.RetryIntervalMs < 10 || sub.RetryIntervalMs > 3600000 {
		return errors.New("invalid subscription, target, timeout or retry interval")
	}
	if sub.BatchSize > 500 {
		return errors.New("batch delivery supports at most 500 events")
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
