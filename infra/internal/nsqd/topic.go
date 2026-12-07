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

// PutMessage retains nsqd's encode-to-backend path. No volatile memory queue
// is used: a successful result includes the diskqueue durability barrier.
func (t *Topic) PutMessage(m *Message) (uint64, error) {
	t.RLock()
	defer t.RUnlock()
	if t.exitFlag {
		return 0, errors.New("topic exiting")
	}
	var buf bytes.Buffer
	if _, err := m.WriteTo(&buf); err != nil {
		return 0, err
	}
	offset, err := t.backend.Append(buf.Bytes())
	if err != nil {
		return 0, err
	}
	t.messageCount.Add(1)
	t.messageBytes.Add(uint64(len(m.Body)))
	return offset, nil
}

func (t *Topic) ReadMessage(offset uint64) (*Message, error) {
	t.RLock()
	defer t.RUnlock()
	if t.exitFlag {
		return nil, errors.New("topic exiting")
	}
	data, err := t.backend.ReadAt(offset)
	if err != nil {
		return nil, err
	}
	m, err := decodeMessage(data)
	if err != nil {
		return nil, err
	}
	m.Offset = offset
	return m, nil
}

func (t *Topic) NextOffset() uint64 { return t.backend.NextOffset() }

func (t *Topic) Close() error {
	t.Lock()
	defer t.Unlock()
	if t.exitFlag {
		return nil
	}
	t.exitFlag = true
	return t.backend.Close()
}
