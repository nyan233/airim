package main

import (
	"context"
	"crypto/sha256"
	"errors"
	"fmt"
	"strings"
	"time"

	metaclient "github.com/nyan233/airim/infra/service/metakv/client"
	metapb "github.com/nyan233/airim/infra/service/metakv/client/pb"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

const catalogKey = "/airim/mq/catalog"

var errCAS = errors.New("metakv catalog version changed")

type metaStore struct{ client *metaclient.Client }

func (m *metaStore) Load(ctx context.Context) (*pb.Catalog, uint64, error) {
	value, err := m.client.Get(ctx, &metapb.GetRequest{Key: catalogKey})
	if err != nil {
		return nil, 0, err
	}
	result := new(pb.Catalog)
	if value.Exists {
		if err = proto.Unmarshal(value.Value, result); err != nil {
			return nil, 0, err
		}
	}
	return result, value.Version, nil
}
func (m *metaStore) Save(ctx context.Context, catalog *pb.Catalog, expected uint64) (uint64, error) {
	data, err := proto.Marshal(catalog)
	if err != nil {
		return 0, err
	}
	next := expected + 1
	result, err := m.client.Put(ctx, &metapb.PutRequest{Key: catalogKey, Value: data, Version: &next})
	if err != nil {
		return 0, err
	}
	if result.Conflict {
		return result.Version, errCAS
	}
	return result.Version, nil
}

// A persistent owner prevents registering independent local logs as a cluster.
// Replacing a lost data volume requires explicit operator recovery of this key.
func (m *metaStore) Claim(ctx context.Context, identity string) error {
	const key = "/airim/mq/owner"
	for attempt := 0; attempt < 3; attempt++ {
		current, err := m.client.Get(ctx, &metapb.GetRequest{Key: key})
		if err != nil {
			return err
		}
		if current.Exists {
			if string(current.Value) != identity {
				return errors.New("another MQ data volume owns this deployment; single-node engine cannot share independent logs")
			}
			return nil
		}
		next := current.Version + 1
		result, err := m.client.Put(ctx, &metapb.PutRequest{Key: key, Value: []byte(identity), Version: &next})
		if err != nil {
			return err
		}
		if !result.Conflict {
			return nil
		}
	}
	return errCAS
}

func (s *Server) loadRaw(ctx context.Context, key string) ([]byte, error) {
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	return append([]byte(nil), s.engine.value(key)...), nil
}
func (s *Server) saveRaw(ctx context.Context, key string, value []byte) error {
	return s.engine.write(ctx, &pb.StateEntry{Key: key, Value: value})
}
func (s *Server) load(ctx context.Context, key string, value proto.Message) error {
	data, err := s.loadRaw(ctx, key)
	if err != nil || len(data) == 0 {
		return err
	}
	return proto.Unmarshal(data, value)
}
func (s *Server) save(ctx context.Context, key string, value proto.Message) error {
	data, err := proto.Marshal(value)
	if err != nil {
		return err
	}
	return s.saveRaw(ctx, key, data)
}
func (s *Server) openLogs(topic *pb.Topic) error {
	if parts := s.logs[topic.Name]; parts != nil {
		if len(parts) != int(topic.Partitions) {
			return errors.New("partition layout differs from retained history")
		}
		return nil
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := s.engine.ensureTopic(ctx, topic.Name, topic.Partitions); err != nil {
		return err
	}
	parts := make([]*logPartition, topic.Partitions)
	for p := range parts {
		next, err := s.engine.nextOffset(ctx, topic.Name, uint32(p))
		if err != nil {
			return err
		}
		parts[p] = &logPartition{queue: s.engine.topics[keyName(topic.Name)][p], base: s.engine.topics[keyName(topic.Name)][p].BaseOffset(), next: next}
	}
	s.logs[topic.Name] = parts
	s.indexes[topic.Name] = make(map[[32]byte]publishLocation)
	return nil
}
func (s *Server) read(ctx context.Context, topic string, partition uint32, offset uint64) (*pb.Message, error) {
	parts := s.logs[topic]
	if int(partition) >= len(parts) || offset >= parts[partition].next {
		return nil, errors.New("message position not found")
	}
	data, err := s.engine.read(ctx, topic, partition, offset)
	if err != nil {
		return nil, err
	}
	result := new(pb.Message)
	if err = proto.Unmarshal(data, result); err != nil {
		return nil, err
	}
	return result, nil
}
func (s *Server) recover(ctx context.Context) error {
	known := map[string]bool{}
	for _, topic := range s.catalog.Topics {
		known[keyName(topic.Name)] = true
	}
	for name, parts := range s.engine.topics {
		if !known[name] {
			for _, part := range parts {
				if part.NextOffset() > part.BaseOffset() {
					return errors.New("HISTORY_LOST: retained messages have no topic configuration")
				}
			}
		}
	}
	for _, topic := range s.catalog.Topics {
		if err := s.openLogs(topic); err != nil {
			return err
		}
		for partition, part := range s.logs[topic.Name] {
			err := s.engine.scan(ctx, topic.Name, uint32(partition), part.base, part.next, func(offset uint64, data []byte) error {
				msg := new(pb.Message)
				if err := proto.Unmarshal(data, msg); err != nil {
					return err
				}
				if msg.Topic != topic.Name || !validName.MatchString(msg.EventId) {
					return errors.New("invalid stored message identity")
				}
				k := sha256.Sum256([]byte(msg.EventId))
				if _, ok := s.indexes[topic.Name][k]; ok {
					return errors.New("duplicate event in durable log")
				}
				s.indexes[topic.Name][k] = publishLocation{partition: uint32(partition), offset: offset, size: uint32(len(data))}
				part.records = append(part.records, recordInfo{hash: msg.Hash, size: uint32(len(data))})
				s.bytes[topic.Name] += uint64(len(data))
				return nil
			})
			if err != nil {
				return fmt.Errorf("recover topic %s: %w", topic.Name, err)
			}
		}
	}
	for _, row := range s.engine.entries("delivery/") {
		delivery := new(pb.Delivery)
		if err := proto.Unmarshal(row.Value, delivery); err != nil {
			return err
		}
		if delivery.State == pb.DeliveryState_INFLIGHT {
			sub := s.subscription(delivery.SubscriptionId)
			if sub.GetRetryUnknown() {
				setOutcome(sub, delivery, nil, errors.New("previous batch interrupted by restart"))
			} else {
				delivery.State = pb.DeliveryState_BLOCKED
				delivery.LastError = status(pb.ErrorCode_MQ_BUSY, "previous attempt outcome unknown after restart; verify consumer before retry")
			}
			if err := s.save(ctx, row.Key, delivery); err != nil {
				return err
			}
		}
		s.states[row.Key] = delivery
	}
	for _, sub := range s.catalog.Subscriptions {
		for partition := range s.logs[sub.Topic] {
			p := uint32(partition)
			next, err := s.engine.cursor(ctx, sub, p)
			if err != nil {
				return err
			}
			start, end := s.bounds(sub, p)
			if next > s.logs[sub.Topic][partition].next {
				return errors.New("HISTORY_LOST: channel cursor exceeds retained log")
			}
			// The durable cursor is the proof of contiguous completion.
			// Only out-of-order outcomes still need individual records.
			if next != 0 && next < start && len(sub.ReplayRanges) == 0 {
				return errors.New("HISTORY_LOST: cursor before retained history")
			}
			advanced := max(start, next)
			for advanced < end {
				d := s.states[deliveryKey(sub.Id, p, advanced)]
				if d == nil || d.State != pb.DeliveryState_COMPLETED {
					break
				}
				advanced++
			}
			if advanced > next && advanced > start {
				if err := s.engine.setCursor(ctx, sub, p, advanced); err != nil {
					return err
				}
				s.releaseCompleted(sub, p, max(start, next), advanced)
				next = advanced
			}
			s.cursorCache[partitionKey(sub.Id, p)] = next
		}
	}
	for _, row := range s.engine.entries("finished/") {
		s.finished[strings.TrimPrefix(row.Key, "finished/")] = true
	}
	return s.completeOperations()
}
