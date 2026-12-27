package main

import (
	"context"
	"encoding/binary"
	"errors"
	"fmt"
	"math"
	"sync"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/service/metakv/client/pb"
	"github.com/nyan233/sokv"
)

const (
	historyLimit = 128
	batchLimit   = 32
	batchBytes   = 4 << 20
	watchLimit   = 32
	maxWatchWait = 15 * time.Second
	maxKeySize   = sokv.MaxKeySize - 9 // One namespace byte and eight version bytes.
	maxValueSize = sokv.MaxValueSize - 1
)

type notification struct {
	changed chan struct{}
	readers int
}

type Server struct {
	db             *sokv.DB
	writes         chan struct{}
	watchSlots     chan struct{}
	watchStreams   atomic.Int64
	writeConflicts atomic.Uint64
	watchBusy      atomic.Uint64
	mu             sync.Mutex
	signals        map[string]*notification
}

func openServer(dir string) (*Server, error) {
	db, err := sokv.Open(sokv.Config{RootDir: dir, Name: "metakv"})
	if err != nil {
		return nil, fmt.Errorf("open metakv: %w", err)
	}
	return &Server{
		db:         db,
		writes:     make(chan struct{}, 1),
		watchSlots: make(chan struct{}, watchLimit),
		signals:    make(map[string]*notification),
	}, nil
}

func (s *Server) Get(ctx context.Context, req *pb.GetRequest) (*pb.GetResponse, error) {
	key := req.GetKey()
	if err := validateKey(key); err != nil {
		return nil, err
	}
	tx, err := s.db.Begin(ctx, true)
	if err != nil {
		return nil, err
	}
	defer tx.Close()

	version, err := readVersion(tx, key)
	if err != nil || version == 0 {
		return &pb.GetResponse{}, err
	}
	event, err := readEvent(tx, key, version)
	if err != nil {
		return nil, err
	}
	return &pb.GetResponse{Exists: !event.Deleted, Value: event.Value, Version: version}, nil
}

func (s *Server) Put(ctx context.Context, req *pb.PutRequest) (*pb.WriteResponse, error) {
	if req == nil {
		return nil, errors.New("put request is required")
	}
	if len(req.Value) > maxValueSize {
		return nil, fmt.Errorf("value must be at most %d bytes", maxValueSize)
	}
	return s.write(ctx, req.Key, req.Version, append([]byte{0}, req.Value...))
}

func (s *Server) Delete(ctx context.Context, req *pb.DeleteRequest) (*pb.WriteResponse, error) {
	if req == nil {
		return nil, errors.New("delete request is required")
	}
	return s.write(ctx, req.Key, req.Version, []byte{1})
}

func (s *Server) write(ctx context.Context, key string, requested *uint64, value []byte) (*pb.WriteResponse, error) {
	if err := validateKey(key); err != nil {
		return nil, err
	}

	// Start the sokv snapshot after any preceding metadata write has committed.
	select {
	case s.writes <- struct{}{}:
	case <-ctx.Done():
		return nil, ctx.Err()
	}
	defer func() { <-s.writes }()
	tx, err := s.db.Begin(ctx, false)
	if err != nil {
		return nil, err
	}
	defer tx.Close()

	current, err := readVersion(tx, key)
	if err != nil {
		return nil, err
	}
	if current == math.MaxUint64 {
		return nil, errors.New("key version exhausted")
	}
	next := current + 1
	if requested != nil && *requested != next {
		s.writeConflicts.Add(1)
		return &pb.WriteResponse{Version: current, Conflict: true}, nil
	}
	if _, err := tx.Put(stateKey(key), binary.BigEndian.AppendUint64(nil, next)); err != nil {
		return nil, err
	}
	if _, err := tx.Put(eventKey(key, next), value); err != nil {
		return nil, err
	}
	if next > historyLimit {
		if _, _, err := tx.Delete(eventKey(key, next-historyLimit)); err != nil {
			return nil, err
		}
	}
	if err := tx.Commit(); err != nil {
		return nil, err
	}
	s.signal(key)
	return &pb.WriteResponse{Version: next}, nil
}

func (s *Server) Watch(ctx context.Context, req *pb.WatchRequest) (*pb.WatchResponse, error) {
	key := req.GetKey()
	if err := validateKey(key); err != nil {
		return nil, err
	}
	wait := min(time.Duration(req.GetMaxWaitMs())*time.Millisecond, maxWatchWait)
	if wait == 0 {
		return s.eventsAfter(ctx, key, req.GetAfterVersion())
	}

	entry, release := s.observe(key)
	defer release()
	timer := time.NewTimer(wait)
	defer timer.Stop()
	var waiting bool
	for {
		changed := s.changed(entry)
		result, err := s.eventsAfter(ctx, key, req.GetAfterVersion())
		if err != nil || result.CompactedBefore != 0 || len(result.Events) != 0 {
			return result, err
		}
		if !waiting {
			select {
			case s.watchSlots <- struct{}{}:
				waiting = true
				defer func() { <-s.watchSlots }()
			default:
				s.watchBusy.Add(1)
				return &pb.WatchResponse{Busy: true}, nil
			}
		}
		select {
		case <-changed:
		case <-timer.C:
			return &pb.WatchResponse{}, nil
		case <-ctx.Done():
			return nil, ctx.Err()
		}
	}
}

func (s *Server) observe(key string) (*notification, func()) {
	s.mu.Lock()
	entry := s.signals[key]
	if entry == nil {
		entry = &notification{changed: make(chan struct{})}
		s.signals[key] = entry
	}
	entry.readers++
	s.mu.Unlock()
	return entry, func() {
		s.mu.Lock()
		defer s.mu.Unlock()
		entry.readers--
		if entry.readers == 0 {
			delete(s.signals, key)
		}
	}
}

// Capture the signal before opening the read snapshot. A later commit is
// either visible in that snapshot or closes the captured channel.
func (s *Server) changed(entry *notification) <-chan struct{} {
	s.mu.Lock()
	defer s.mu.Unlock()
	return entry.changed
}

func (s *Server) signal(key string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if entry := s.signals[key]; entry != nil {
		close(entry.changed)
		entry.changed = make(chan struct{})
	}
}

func (s *Server) eventsAfter(ctx context.Context, key string, after uint64) (*pb.WatchResponse, error) {
	tx, err := s.db.Begin(ctx, true)
	if err != nil {
		return nil, err
	}
	defer tx.Close()
	current, err := readVersion(tx, key)
	if err != nil {
		return nil, err
	}
	response := &pb.WatchResponse{}
	if after >= current {
		return response, nil
	}
	if current > historyLimit && after < current-historyLimit {
		response.CompactedBefore = current - historyLimit + 1
		return response, nil
	}
	bytes := 0
	for version := after; version < current && len(response.Events) < batchLimit; {
		version++
		event, err := readEvent(tx, key, version)
		if err != nil {
			return nil, err
		}
		bytes += len(event.Value)
		if bytes > batchBytes && len(response.Events) > 0 {
			break
		}
		response.Events = append(response.Events, event)
	}
	return response, nil
}

func validateKey(key string) error {
	if len(key) == 0 || len(key) > maxKeySize {
		return fmt.Errorf("key must be between 1 and %d bytes", maxKeySize)
	}
	return nil
}

func stateKey(key string) []byte {
	return append([]byte{0}, key...)
}

func eventKey(key string, version uint64) []byte {
	return binary.BigEndian.AppendUint64(append([]byte{1}, key...), version)
}

func readVersion(tx *sokv.Transaction, key string) (uint64, error) {
	value, found, err := tx.Get(stateKey(key))
	if err != nil || !found {
		return 0, err
	}
	if len(value) != 8 {
		return 0, fmt.Errorf("invalid stored version for key %q", key)
	}
	return binary.BigEndian.Uint64(value), nil
}

func readEvent(tx *sokv.Transaction, key string, version uint64) (*pb.Event, error) {
	value, found, err := tx.Get(eventKey(key, version))
	if err != nil {
		return nil, err
	}
	if !found || len(value) == 0 || value[0] > 1 {
		return nil, fmt.Errorf("invalid stored event for key %q at version %d", key, version)
	}
	return &pb.Event{Version: version, Deleted: value[0] == 1, Value: value[1:]}, nil
}
