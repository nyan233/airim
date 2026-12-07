package nsqd

import (
	"errors"
	"testing"
	"time"
)

func channelMessage(offset uint64) *Message {
	var id MessageID
	id[0] = byte(offset)
	m := NewMessage(id, nil)
	m.Offset = offset
	return m
}

func TestFailedDurableCommitRetainsAttemptOwnership(t *testing.T) {
	c := newChannel()
	a := channelMessage(0)
	if err := c.StartInFlightTimeout(a, 7, time.Second, 0, true, 1); err != nil {
		t.Fatal(err)
	}
	failed := errors.New("storage full")
	if err := c.FinishMessage(7, a.ID, 1, func() error { return failed }); !errors.Is(err, failed) {
		t.Fatal("persistence error was lost", err)
	}
	if err := c.StartInFlightTimeout(channelMessage(1), 7, time.Second, 1, true, 1); err == nil {
		t.Fatal("next attempt started before durable acknowledgement")
	}
	if err := c.FinishMessage(7, a.ID, 1, nil); err != nil {
		t.Fatal("original owner lost its attempt", err)
	}
}

func TestOrderedFailureRetainsHeadAndOwnership(t *testing.T) {
	c := newChannel()
	a, b := channelMessage(0), channelMessage(1)
	if err := c.StartInFlightTimeout(a, 7, time.Second, 0, true, 1); err != nil {
		t.Fatal(err)
	}
	if err := c.FinishMessage(8, a.ID, 1, nil); err == nil {
		t.Fatal("another owner acknowledged the attempt")
	}
	if err := c.FinishMessage(7, a.ID, 0, nil); err != nil {
		t.Fatal(err)
	}
	if err := c.StartInFlightTimeout(b, 7, time.Second, 0, true, 1); err == nil {
		t.Fatal("B overtook failed A")
	}
	if err := c.StartInFlightTimeout(b, 7, time.Second, 1, true, 1); err == nil {
		t.Fatal("attempt changed the ordered head without acknowledgement")
	}
	if err := c.StartInFlightTimeout(a, 7, time.Second, 0, true, 1); err != nil {
		t.Fatal(err)
	}
	if err := c.FinishMessage(7, a.ID, 1, nil); err != nil {
		t.Fatal(err)
	}
	if err := c.StartInFlightTimeout(b, 7, time.Second, 1, true, 1); err != nil {
		t.Fatal(err)
	}
}

func TestConcurrentAcknowledgementCannotSkipRunningMessage(t *testing.T) {
	c := newChannel()
	a, b := channelMessage(0), channelMessage(1)
	for _, m := range []*Message{a, b} {
		if err := c.StartInFlightTimeout(m, 7, time.Second, 0, false, 2); err != nil {
			t.Fatal(err)
		}
	}
	if err := c.FinishMessage(7, b.ID, 2, nil); err == nil {
		t.Fatal("completion skipped running A")
	}
	if err := c.FinishMessage(7, b.ID, 0, nil); err != nil {
		t.Fatal(err)
	}
	if err := c.FinishMessage(7, a.ID, 2, nil); err != nil {
		t.Fatal(err)
	}
}
