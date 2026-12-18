package main

import (
	"context"
	"crypto/rand"
	"encoding/binary"
	"errors"
	"fmt"
	"hash/crc32"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/internal/nsqd"
	"github.com/nyan233/airim/infra/internal/nsqd/diskqueue"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
)

// diskEngine embeds the adapted nsqd Topic/Channel and disk queue code. The
// journal has its own lock and is independent of the physical topic writers.
type diskEngine struct {
	wal          sync.Mutex
	dir          string
	journalBytes uint64
	lastSnapshot time.Time
	runtime      *nsqd.Topic
	topics       map[string][]*nsqd.Topic // keyName(topic) -> partition Topics
	values       map[string][]byte        // projection of the durable runtime journal
}

func openDiskEngine(ctx context.Context, dir string) (_ *diskEngine, err error) {
	e := &diskEngine{dir: dir, topics: map[string][]*nsqd.Topic{}, values: map[string][]byte{}}
	defer func() {
		if err != nil {
			_ = e.Close()
		}
	}()
	if err = os.MkdirAll(filepath.Join(dir, "topics"), 0700); err != nil {
		return nil, err
	}
	format, formatErr := os.ReadFile(filepath.Join(dir, "format"))
	if formatErr == nil {
		if string(format) != "AIRIMNSQD1" {
			return nil, errors.New("invalid MQ engine format")
		}
		if _, err = os.Stat(filepath.Join(dir, "runtime", "queue.diskqueue.meta.dat")); err != nil {
			return nil, fmt.Errorf("HISTORY_LOST: runtime journal missing: %w", err)
		}
	} else if !errors.Is(formatErr, os.ErrNotExist) {
		return nil, formatErr
	}
	e.runtime, err = nsqd.OpenTopic(filepath.Join(dir, "runtime"))
	if err != nil {
		return nil, err
	}
	start, err := e.loadSnapshot()
	if err != nil {
		return nil, err
	}
	e.lastSnapshot = time.Now()
	for offset := start; offset < e.runtime.NextOffset(); offset++ {
		if err = ctx.Err(); err != nil {
			return nil, err
		}
		record, readErr := e.runtime.ReadMessage(offset)
		if readErr != nil {
			return nil, readErr
		}
		e.journalBytes += uint64(len(record.Body))
		batch := new(pb.StateBatch)
		if err = proto.Unmarshal(record.Body, batch); err != nil {
			return nil, err
		}
		if err = e.apply(batch); err != nil {
			return nil, err
		}
	}
	entries, err := os.ReadDir(filepath.Join(dir, "topics"))
	if err != nil {
		return nil, err
	}
	for _, entry := range entries {
		if !entry.IsDir() || len(entry.Name()) != 64 {
			return nil, errors.New("invalid retained topic directory")
		}
		layout, readErr := os.ReadFile(filepath.Join(dir, "topics", entry.Name(), "layout"))
		if errors.Is(readErr, os.ErrNotExist) {
			// Topic creation may have stopped before publishing its layout. No
			// publish can succeed until that step; ensureTopic completes it.
			retained, globErr := filepath.Glob(filepath.Join(dir, "topics", entry.Name(), "*", "queue.diskqueue.[0-9]*.dat"))
			if globErr != nil || len(retained) != 0 {
				return nil, errors.New("HISTORY_LOST: retained topic has no partition layout")
			}
			continue
		}
		if readErr != nil {
			return nil, readErr
		}
		if len(layout) != 8 || crc32.ChecksumIEEE(layout[:4]) != binary.BigEndian.Uint32(layout[4:]) {
			return nil, errors.New("invalid retained partition layout")
		}
		if err = e.openPartitions(entry.Name(), binary.BigEndian.Uint32(layout), true); err != nil {
			return nil, err
		}
	}
	if err = e.syncDirectories(dir); err != nil {
		return nil, err
	}
	if formatErr != nil {
		if err = diskqueue.WriteFile(filepath.Join(dir, "format"), []byte("AIRIMNSQD1")); err != nil {
			return nil, err
		}
	}
	return e, nil
}

func (e *diskEngine) syncDirectories(path string) error {
	for {
		if err := diskqueue.SyncDirectory(path); err != nil {
			return err
		}
		if path == e.dir {
			return diskqueue.SyncDirectory(filepath.Dir(path))
		}
		path = filepath.Dir(path)
	}
}

func (e *diskEngine) Close() error {
	var err error
	for _, parts := range e.topics {
		for _, part := range parts {
			err = errors.Join(err, part.Close())
		}
	}
	if e.runtime != nil {
		err = errors.Join(err, e.runtime.Close())
	}
	return err
}

func (e *diskEngine) openPartitions(name string, count uint32, existing bool) error {
	if count == 0 || count > 64 {
		return errors.New("invalid retained partition count")
	}
	var parts []*nsqd.Topic
	for p := uint32(0); p < count; p++ {
		path := filepath.Join(e.dir, "topics", name, fmt.Sprintf("%010d", p))
		if existing {
			if _, err := os.Stat(filepath.Join(path, "queue.diskqueue.meta.dat")); err != nil {
				for _, part := range parts {
					_ = part.Close()
				}
				return fmt.Errorf("HISTORY_LOST: retained partition missing: %w", err)
			}
		}
		part, err := nsqd.OpenTopic(path)
		if err != nil {
			for _, opened := range parts {
				_ = opened.Close()
			}
			return err
		}
		parts = append(parts, part)
	}
	e.topics[name] = parts
	return nil
}

func (e *diskEngine) ensureTopic(ctx context.Context, topic string, count uint32) error {
	if err := ctx.Err(); err != nil {
		return err
	}
	name := keyName(topic)
	if parts := e.topics[name]; parts != nil {
		if len(parts) != int(count) {
			return errors.New("partition layout differs from topic configuration")
		}
		return nil
	}
	if err := e.openPartitions(name, count, false); err != nil {
		return err
	}
	var layout [8]byte
	binary.BigEndian.PutUint32(layout[:4], count)
	binary.BigEndian.PutUint32(layout[4:], crc32.ChecksumIEEE(layout[:4]))
	path := filepath.Join(e.dir, "topics", name)
	if err := diskqueue.WriteFile(filepath.Join(path, "layout"), layout[:]); err != nil {
		return err
	}
	return e.syncDirectories(path)
}

func (e *diskEngine) partition(topic string, p uint32) (*nsqd.Topic, error) {
	parts := e.topics[keyName(topic)]
	if int(p) >= len(parts) {
		return nil, errors.New("partition not found")
	}
	return parts[p], nil
}

func (e *diskEngine) nextOffset(ctx context.Context, topic string, p uint32) (uint64, error) {
	if err := ctx.Err(); err != nil {
		return 0, err
	}
	part, err := e.partition(topic, p)
	if err != nil {
		return 0, err
	}
	return part.NextOffset(), nil
}

func (e *diskEngine) scan(ctx context.Context, topic string, p uint32, start, end uint64, receive func(uint64, []byte) error) error {
	part, err := e.partition(topic, p)
	if err != nil {
		return err
	}
	if start < part.BaseOffset() || end > part.NextOffset() {
		return errors.New("HISTORY_LOST: requested history is unavailable")
	}
	for offset := start; offset < end; offset++ {
		if err := ctx.Err(); err != nil {
			return err
		}
		msg, err := part.ReadMessage(offset)
		if err != nil {
			return err
		}
		if err = receive(offset, msg.Body); err != nil {
			return err
		}
	}
	return nil
}

func (e *diskEngine) read(ctx context.Context, topic string, p uint32, offset uint64) ([]byte, error) {
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	part, err := e.partition(topic, p)
	if err != nil {
		return nil, err
	}
	msg, err := part.ReadMessage(offset)
	if err != nil {
		return nil, err
	}
	return msg.Body, nil
}

func newQueueMessage(data []byte) (*nsqd.Message, error) {
	var id nsqd.MessageID
	if _, err := rand.Read(id[:]); err != nil {
		return nil, err
	}
	return nsqd.NewMessage(id, data), nil
}

func (e *diskEngine) append(ctx context.Context, topic string, p uint32, data []byte) (uint64, error) {
	if err := ctx.Err(); err != nil {
		return 0, err
	}
	part, err := e.partition(topic, p)
	if err != nil {
		return 0, err
	}
	msg, err := newQueueMessage(data)
	if err != nil {
		return 0, err
	}
	return part.PutMessage(msg)
}

func (e *diskEngine) validate(batch *pb.StateBatch) error {
	seen := map[string]bool{}
	for _, entry := range batch.Updates {
		if entry == nil || entry.Key == "" || seen[entry.Key] {
			return errors.New("invalid runtime state batch")
		}
		if strings.HasPrefix(entry.Key, "cursor/") {
			previous := e.values[entry.Key]
			if len(entry.Value) != 8 || (len(previous) == 8 && binary.BigEndian.Uint64(entry.Value) < binary.BigEndian.Uint64(previous)) {
				return errors.New("invalid or decreasing channel cursor")
			}
		}
		seen[entry.Key] = true
	}
	return nil
}

func (e *diskEngine) apply(batch *pb.StateBatch) error {
	if err := e.validate(batch); err != nil {
		return err
	}
	for _, entry := range batch.Updates {
		e.values[entry.Key] = append([]byte(nil), entry.Value...)
	}
	return nil
}

func (e *diskEngine) write(ctx context.Context, entries ...*pb.StateEntry) error {
	if err := ctx.Err(); err != nil {
		return err
	}
	return e.commit([]*pb.StateBatch{{Updates: entries}})
}

// Preserve individual journal frames for recovery. One grouped append shares
// the sync barrier; it can contain independent starts and acknowledgements.
func (e *diskEngine) commit(batches []*pb.StateBatch) error {
	if len(batches) == 0 {
		return nil
	}
	e.wal.Lock()
	defer e.wal.Unlock()
	records := make([]*nsqd.Message, len(batches))
	for i, b := range batches {
		if err := e.validate(b); err != nil {
			return err
		}
		data, err := proto.Marshal(b)
		if err != nil {
			return err
		}
		if len(data) > 2<<20 {
			return errors.New("runtime state batch exceeds 2 MiB")
		}
		if records[i], err = newQueueMessage(data); err != nil {
			return err
		}
	}
	if _, err := e.runtime.PutMessages(records, true); err != nil {
		return err
	}
	for i, b := range batches {
		e.journalBytes += uint64(len(records[i].Body))
		if err := e.apply(b); err != nil {
			return err
		}
	}
	return nil
}

func (e *diskEngine) value(key string) []byte {
	e.wal.Lock()
	defer e.wal.Unlock()
	return e.values[key] // immutable once published
}
func (e *diskEngine) journalStats() (uint64, time.Time) {
	e.wal.Lock()
	defer e.wal.Unlock()
	return e.journalBytes, e.lastSnapshot
}
func (e *diskEngine) entries(prefix string) []*pb.StateEntry {
	e.wal.Lock()
	defer e.wal.Unlock()
	return e.entriesLocked(prefix)
}
func (e *diskEngine) entriesLocked(prefix string) []*pb.StateEntry {
	var result []*pb.StateEntry
	for key, value := range e.values {
		if strings.HasPrefix(key, prefix) {
			result = append(result, &pb.StateEntry{Key: key, Value: append([]byte(nil), value...)})
		}
	}
	sort.Slice(result, func(i, j int) bool { return result[i].Key < result[j].Key })
	return result
}

func (e *diskEngine) cursor(ctx context.Context, sub *pb.Subscription, p uint32) (uint64, error) {
	if err := ctx.Err(); err != nil {
		return 0, err
	}
	data := e.value("cursor/" + partitionKey(sub.Id, p))
	if data == nil {
		return 0, nil
	}
	if len(data) != 8 {
		return 0, errors.New("invalid channel cursor")
	}
	return binary.BigEndian.Uint64(data), nil
}

func cursorEntry(sub *pb.Subscription, p uint32, next uint64) *pb.StateEntry {
	data := make([]byte, 8)
	binary.BigEndian.PutUint64(data, next)
	return &pb.StateEntry{Key: "cursor/" + partitionKey(sub.Id, p), Value: data}
}

func (e *diskEngine) setCursor(ctx context.Context, sub *pb.Subscription, p uint32, next uint64) error {
	return e.write(ctx, cursorEntry(sub, p, next))
}

func (e *diskEngine) startAttempt(topic *pb.Topic, sub *pb.Subscription, delivery *pb.Delivery, next uint64) error {
	part, err := e.partition(topic.Name, delivery.Location.Partition)
	if err != nil {
		return err
	}
	msg, err := part.ReadMessage(delivery.Location.Offset)
	if err != nil {
		return err
	}
	return part.GetChannel(sub.Id).StartInFlightTimeout(msg, int64(delivery.OwnerEpoch), time.Duration(sub.TimeoutMs)*time.Millisecond, next, topic.Mode == pb.DeliveryMode_ORDERED, topic.MaxInflightPerPartition)
}

func (e *diskEngine) finishAttempt(sub *pb.Subscription, delivery *pb.Delivery, next uint64, entries ...*pb.StateEntry) error {
	part, err := e.partition(sub.Topic, delivery.Location.Partition)
	if err != nil {
		return err
	}
	msg, err := part.ReadMessage(delivery.Location.Offset)
	if err != nil {
		return err
	}
	return part.GetChannel(sub.Id).FinishMessage(int64(delivery.OwnerEpoch), msg.ID, next, func() error {
		return e.write(context.Background(), entries...)
	})
}

func openIdentity(dir string) ([]byte, error) {
	path := filepath.Join(dir, "identity")
	identity, err := os.ReadFile(path)
	if err == nil {
		if len(identity) != 16 {
			return nil, errors.New("invalid MQ identity")
		}
		return identity, nil
	}
	if !errors.Is(err, os.ErrNotExist) {
		return nil, err
	}
	identity = make([]byte, 16)
	if _, err = rand.Read(identity); err != nil {
		return nil, err
	}
	if err = diskqueue.WriteFile(path, identity); err != nil {
		return nil, err
	}
	return identity, nil
}
