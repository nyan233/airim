package main

import (
	"context"
	"errors"
	"os"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	metaclient "github.com/nyan233/airim/infra/service/metakv/client"
	metapb "github.com/nyan233/airim/infra/service/metakv/client/pb"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

func main() {
	rpc.Main(ServiceName, func(ctx context.Context) (err error) {
		dir := os.Getenv("AIRIM_DATA_DIR")
		if dir == "" {
			dir = "data/mq"
		}
		nodeID := os.Getenv("AIRIM_NODE_ID")
		if nodeID == "" {
			nodeID = "mq-single"
			if err := os.Setenv("AIRIM_NODE_ID", nodeID); err != nil {
				return err
			}
		}
		store := &metaStore{client: metaclient.NewClient("")}
		s, err := openServer(ctx, dir, nodeID, store)
		if err != nil {
			return err
		}
		defer func() { err = errors.Join(err, s.Close()) }()
		s.registerMetrics(ctx)
		runCtx, cancel := context.WithCancel(ctx)
		defer cancel()
		s.stop = cancel
		schedulerDone := s.start(runCtx)
		watchDone := make(chan error, 1)
		go func() {
			watchErr := s.watchCatalog(runCtx, store)
			if watchErr != nil && runCtx.Err() == nil {
				cancel()
			}
			watchDone <- watchErr
		}()
		err = rpc.ServeWithLifecycle(runCtx, ServiceName, &rpcMethods{server: s}, rpc.Lifecycle{
			Ready: func() {
				s.mu.Lock()
				if !s.draining {
					s.ready = true
					s.signal()
				}
				s.mu.Unlock()
			},
			BeforeDrain: s.beginDrain,
			Drain:       s.drain,
		}, "gateway")
		cancel()
		<-schedulerDone
		watchErr := <-watchDone
		if !errors.Is(watchErr, context.Canceled) {
			err = errors.Join(err, watchErr)
		}
		return err
	})
}

func (s *Server) watchCatalog(ctx context.Context, store *metaStore) error {
	for ctx.Err() == nil {
		s.mu.Lock()
		version := s.version
		s.mu.Unlock()
		err := store.client.Subscribe(ctx, catalogKey, version, func(event *metapb.Event) error {
			if event.Deleted {
				return errors.New("MQ catalog deleted")
			}
			catalog := new(pb.Catalog)
			if err := proto.Unmarshal(event.Value, catalog); err != nil {
				return err
			}
			return s.applyCatalog(catalog, event.Version)
		})
		if ctx.Err() != nil {
			return ctx.Err()
		}
		if !errors.Is(err, metaclient.ErrCompacted) {
			return err
		}
		pollCtx, cancel := context.WithTimeout(ctx, 5*time.Second)
		catalog, newVersion, loadErr := store.Load(pollCtx)
		cancel()
		if loadErr != nil {
			return loadErr
		}
		loadErr = s.applyCatalog(catalog, newVersion)
		if loadErr != nil {
			return loadErr
		}
	}
	return ctx.Err()
}
func (s *Server) applyCatalog(catalog *pb.Catalog, version uint64) error {
	s.flushMu.Lock()
	defer s.flushMu.Unlock()
	s.mu.Lock()
	defer s.mu.Unlock()
	if version <= s.version {
		return nil
	}
	if err := validateCatalog(catalog); err != nil {
		return err
	}
	for _, old := range s.catalog.Topics {
		var next *pb.Topic
		for _, t := range catalog.Topics {
			if t.Name == old.Name {
				next = t
				break
			}
		}
		if next == nil && s.bytes[old.Name]+s.reserved[old.Name] > 0 {
			return errors.New("cannot remove nonempty topic through metakv")
		}
		if next != nil && (next.Mode != old.Mode || next.Partitions != old.Partitions || next.SyncMode != old.SyncMode) {
			return errors.New("topic mode and partition migration is not supported")
		}
	}
	for _, old := range s.catalog.Subscriptions {
		var next *pb.Subscription
		for _, sub := range catalog.Subscriptions {
			if sub.Id == old.Id {
				next = sub
				break
			}
		}
		if next == nil && (s.unfinished(old) > 0 || s.activeFor(old.Id) > 0) {
			return errors.New("cannot remove active subscription")
		}
		if next != nil && (next.Topic != old.Topic || !proto.Equal(&pb.Subscription{ReplayRanges: next.ReplayRanges}, &pb.Subscription{ReplayRanges: old.ReplayRanges})) {
			return errors.New("subscription history range is immutable")
		}
		if next != nil && (next.TargetService != old.TargetService || next.TargetMethod != old.TargetMethod || next.BatchSize != old.BatchSize || next.RetryUnknown != old.RetryUnknown) && (!old.Paused || s.activeFor(old.Id) > 0) {
			return errors.New("pause and drain before changing subscription target")
		}
		if next == nil || next.RetryUnknown != old.RetryUnknown {
			if err := s.syncSubscription(old); err != nil {
				return err
			}
		}
	}
	for _, topic := range catalog.Topics {
		if err := s.openLogs(topic); err != nil {
			return err
		}
	}
	for _, sub := range catalog.Subscriptions {
		if len(sub.ReplayRanges) > 0 && s.subscription(sub.Id) == nil {
			for _, r := range sub.ReplayRanges {
				part := s.logs[sub.Topic][r.Partition]
				if r.StartOffset < part.base || r.EndOffset >= part.next {
					return errors.New("replay outside retained log")
				}
			}
		}
	}
	sortedTopics(catalog)
	s.catalog = catalog
	for id := range s.flows {
		if s.subscription(id) == nil {
			delete(s.flows, id)
		}
	}
	s.version = version
	s.signal()
	return nil
}
