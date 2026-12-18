package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/binary"
	"errors"
	"log/slog"
	"time"

	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

func (s *Server) maintain(now time.Time) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if !s.ready || s.draining || s.fatal != nil {
		return
	}
	trimmed := false
	for _, topic := range s.catalog.Topics {
		changed, err := s.reclaim(topic, now)
		if err != nil {
			s.failStorage(err)
			return
		}
		trimmed = trimmed || changed
	}
	e := s.engine
	size, last := e.journalStats()
	if trimmed || size >= 64<<20 || now.Sub(last) >= 5*time.Minute {
		if err := e.checkpoint(now); err != nil {
			s.failStorage(err)
		}
	}
}

// A bounded replay pins its unread range only. Paused, retrying and blocked
// subscriptions all keep their normal cursors. A topic without a regular
// subscription has no evidence that its complete history was consumed.
func (s *Server) confirmed(topic string, p uint32) (uint64, []byte) {
	part := s.logs[topic][p]
	end := part.next
	found := false
	membership := sha256.New()
	for _, sub := range s.catalog.Subscriptions {
		if sub.Topic != topic {
			continue
		}
		membership.Write([]byte(sub.Id + "/"))
		cursor := s.cursorCache[partitionKey(sub.Id, p)]
		// Dispatch can run ahead of the durable acknowledgement in ASYNC mode.
		if sub.RetryUnknown && s.topic(topic).SyncMode == pb.SyncMode_ASYNC {
			saved, err := s.engine.cursor(context.Background(), sub, p)
			if err != nil {
				return part.base, nil
			}
			cursor = min(cursor, saved)
		}
		if len(sub.ReplayRanges) == 0 {
			found = true
			end = min(end, max(part.base, cursor))
		} else {
			start, stop := s.bounds(sub, p)
			if max(start, cursor) < stop {
				end = min(end, max(start, cursor))
			}
		}
	}
	if !found {
		end = part.base
	}
	return end, membership.Sum(nil)
}

// The retention clock starts on observing a fully acknowledged segment,
// never from the (publisher-supplied) message creation timestamp. Journal
// one compact list of (exclusive segment end, confirmation time) per shard.
func (s *Server) expiredThrough(topic *pb.Topic, p uint32, now time.Time) (uint64, error) {
	part := s.logs[topic.Name][p]
	confirmed, members := s.confirmed(topic.Name, p)
	if confirmed <= part.base {
		return part.base, nil
	}
	keep := time.Hour
	if topic.RetentionSeconds != nil {
		keep = time.Duration(topic.GetRetentionSeconds()) * time.Second
	}
	if keep == 0 {
		return confirmed, nil
	}
	key := "retention/" + partitionKey(topic.Name, p)
	old := s.engine.value(key)
	marks := make(map[uint64]int64)
	if bytes.HasPrefix(old, members) {
		rows := old[len(members):]
		if len(rows)%16 != 0 {
			return 0, errors.New("invalid retention marks")
		}
		for len(rows) > 0 {
			marks[binary.BigEndian.Uint64(rows)] = int64(binary.BigEndian.Uint64(rows[8:]))
			rows = rows[16:]
		}
	}
	value := members
	end := part.base
	prefix := true
	queue := s.engine.topics[keyName(topic.Name)][p]
	for _, stop := range queue.SegmentEnds() {
		if stop > confirmed || (stop == part.next && now.Sub(part.lastAppend) < 5*time.Second) {
			break
		}
		at, ok := marks[stop]
		if !ok {
			at = now.UnixMilli()
		}
		if prefix && at <= now.Add(-keep).UnixMilli() {
			end = stop
			continue
		}
		prefix = false
		value = binary.BigEndian.AppendUint64(value, stop)
		value = binary.BigEndian.AppendUint64(value, uint64(at))
	}
	if !bytes.Equal(value, old) {
		if err := s.saveRaw(context.Background(), key, value); err != nil {
			return 0, err
		}
	}
	return end, nil
}

func (s *Server) reclaim(topic *pb.Topic, now time.Time) (bool, error) {
	parts := s.logs[topic.Name]
	queues := s.engine.topics[keyName(topic.Name)]
	var removed uint64
	for i, part := range parts {
		if part.base == part.next {
			continue
		}
		end, err := s.expiredThrough(topic, uint32(i), now)
		if err != nil {
			return false, err
		}
		if end <= part.base {
			continue
		}
		if err = queues[i].TrimBefore(end); err != nil {
			return false, err
		}
		base := queues[i].BaseOffset()
		removed += base - part.base
		count := base - part.base
		part.records = part.records[count:]
		if len(part.records) == 0 {
			part.records = nil
		} else if count >= uint64(len(part.records)) {
			part.records = append([]recordInfo(nil), part.records...)
		}
		part.base = base
	}
	if removed == 0 {
		return false, nil
	}
	// Drop map capacity too when most of a topic has been reclaimed.
	index := s.indexes[topic.Name]
	if removed > uint64(len(index)) {
		return false, errors.New("invalid retained event count")
	}
	shrink := removed*2 >= uint64(len(index))
	if shrink {
		s.indexes[topic.Name] = make(map[[32]byte]publishLocation, len(index)-int(removed))
	}
	for key, loc := range index {
		if loc.offset < parts[loc.partition].base {
			s.bytes[topic.Name] -= uint64(loc.size)
			delete(index, key)
		} else if shrink {
			s.indexes[topic.Name][key] = loc
		}
	}
	slog.Info("mq cleanup", "topic", topic.Name, "messages", removed, "retained_bytes", s.bytes[topic.Name])
	return true, nil
}
