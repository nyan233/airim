// Adapted from github.com/nsqio/nsq v1.3.0/nsqd/channel.go (MIT).
// The in-flight ownership map and explicit FinishMessage contract are retained.
// Automatic timeout/requeue is replaced by RPC outcome and durable state writes.
package nsqd

import (
	"errors"
	"sync"
	"time"
)

type Channel struct {
	inFlightMutex    sync.Mutex
	inFlightMessages map[MessageID]*Message
	next             uint64
	initialized      bool
}

func newChannel() *Channel {
	return &Channel{inFlightMessages: make(map[MessageID]*Message)}
}

// StartInFlightTimeout retains nsqd's per-attempt ownership tracking. airim
// additionally checks the ordered head/concurrency budget under the same lock.
// The RPC deadline is recorded, but expiration never requeues an unknown result.
func (c *Channel) StartInFlightTimeout(msg *Message, clientID int64, timeout time.Duration, next uint64, ordered bool, maxInflight uint32) error {
	c.inFlightMutex.Lock()
	defer c.inFlightMutex.Unlock()
	if !c.initialized {
		// The first attempt restores this Channel's durable cursor (including
		// an explicitly bounded replay). Later starts cannot move the head.
		c.next = next
		c.initialized = true
	}
	if next != c.next || msg.Offset < next {
		return errors.New("attempt must use the committed channel cursor")
	}
	if ordered && (msg.Offset != next || len(c.inFlightMessages) != 0) {
		return errors.New("ordered channel must retain its unfinished head")
	}
	if maxInflight == 0 || len(c.inFlightMessages) >= int(maxInflight) {
		return errors.New("channel in-flight limit reached")
	}
	if _, ok := c.inFlightMessages[msg.ID]; ok {
		return errors.New("ID already in flight")
	}
	msg.clientID = clientID
	msg.deliveryTS = time.Now()
	msg.pri = msg.deliveryTS.Add(timeout).UnixNano()
	c.inFlightMessages[msg.ID] = msg
	c.next = next
	return nil
}

// FinishMessage releases the owned RPC slot. The service decides when to
// checkpoint an outcome and keeps failed ordered heads in their hash lanes.
// A buffered cursor alone is never sufficient to reclaim log segments.
func (c *Channel) FinishMessage(clientID int64, id MessageID, next uint64, commit func() error) error {
	c.inFlightMutex.Lock()
	defer c.inFlightMutex.Unlock()
	msg, ok := c.inFlightMessages[id]
	if !ok {
		return errors.New("ID not in flight")
	}
	if msg.clientID != clientID {
		return errors.New("client does not own message")
	}
	if next < c.next {
		return errors.New("channel cursor cannot move backwards")
	}
	for otherID, other := range c.inFlightMessages {
		if otherID != id && other.Offset < next {
			return errors.New("channel cursor cannot skip an in-flight message")
		}
	}
	if commit != nil {
		if err := commit(); err != nil {
			return err
		}
	}
	delete(c.inFlightMessages, id)
	c.next = next
	return nil
}
