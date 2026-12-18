// Adapted from github.com/nsqio/nsq v1.3.0/nsqd/topic.go (MIT).
// See LICENSE and UPSTREAM.md for the retained backend and RPC adaptations.
package nsqd

import (
	"bytes"
	"errors"
	"sync"
	"sync/atomic"

	"github.com/nyan233/airim/infra/internal/nsqd/diskqueue"
)

// Topic is one retained partition. Channels are independent subscription
// views over the same durable message data. This replaces nsqd's destructive
// messagePump fan-out with explicit reads and acknowledgements.
type Topic struct {
	messageCount atomic.Uint64
	messageBytes atomic.Uint64
	sync.RWMutex
	channelMap map[string]*Channel
	backend    *diskqueue.Queue
	exitFlag   bool
}

func OpenTopic(dir string) (*Topic, error) {
	backend, err := diskqueue.Open(dir, 16<<20, 2<<20+minValidMsgLength)
	if err != nil {
		return nil, err
	}
	return &Topic{channelMap: map[string]*Channel{}, backend: backend}, nil
}

func (t *Topic) GetChannel(name string) *Channel {
	t.Lock()
	defer t.Unlock()
	channel, ok := t.channelMap[name]
	if !ok {
		channel = newChannel()
		t.channelMap[name] = channel
	}
	return channel
}

func (t *Topic) PutMessage(m *Message) (uint64, error) {
	return t.PutMessages([]*Message{m}, true)
}

func (t *Topic) PutMessages(messages []*Message, syncNow bool) (uint64, error) {
	t.RLock()
	defer t.RUnlock()
	if t.exitFlag {
		return 0, errors.New("topic exiting")
	}
	records := make([][]byte, len(messages))
	var size uint64
	for i, m := range messages {
		var buf bytes.Buffer
		buf.Grow(len(m.Body) + minValidMsgLength)
		if _, err := m.WriteTo(&buf); err != nil {
			return 0, err
		}
		records[i] = buf.Bytes()
		size += uint64(len(m.Body))
	}
	offset, err := t.backend.AppendBatch(records, syncNow)
	if err != nil {
		return 0, err
	}
	t.messageCount.Add(uint64(len(messages)))
	t.messageBytes.Add(size)
	return offset, nil
}

func (t *Topic) ReadMessages(offsets []uint64) ([]*Message, error) {
	frames, err := t.backend.ReadBatch(offsets)
	if err != nil {
		return nil, err
	}
	msgs := make([]*Message, len(frames))
	for i, data := range frames {
		m, err := decodeMessage(data)
		if err != nil {
			return nil, err
		}
		m.Offset = offsets[i]
		msgs[i] = m
	}
	return msgs, nil
}

func (t *Topic) ReadMessage(offset uint64) (*Message, error) {
	msgs, err := t.ReadMessages([]uint64{offset})
	if err != nil {
		return nil, err
	}
	return msgs[0], nil
}

func (t *Topic) Sync() error           { return t.backend.Sync() }
func (t *Topic) DurableOffset() uint64 { return t.backend.DurableOffset() }
func (t *Topic) NextOffset() uint64    { return t.backend.NextOffset() }

func (t *Topic) BaseOffset() uint64             { return t.backend.BaseOffset() }
func (t *Topic) SegmentEnds() []uint64          { return t.backend.SegmentEnds() }
func (t *Topic) TrimBefore(offset uint64) error { return t.backend.TrimBefore(offset) }

func (t *Topic) Close() error {
	t.Lock()
	defer t.Unlock()
	if t.exitFlag {
		return nil
	}
	t.exitFlag = true
	return t.backend.Close()
}
