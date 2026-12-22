// Package master runs a callback on one replica per service and election group.
// All participants must share the same metakv and lease timing protocol.
package master

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"log/slog"
	"os"
	"regexp"
	"sync/atomic"
	"time"

	metakv "github.com/nyan233/airim/infra/service/metakv/client"
	"github.com/nyan233/airim/infra/service/metakv/client/pb"
)

const (
	poll      = 2 * time.Second
	timeout   = 2 * time.Second
	renew     = 3 * time.Second
	stopAfter = 8 * time.Second
	takeOver  = 12 * time.Second
)

type store interface {
	Get(context.Context, *pb.GetRequest) (*pb.GetResponse, error)
	Put(context.Context, *pb.PutRequest) (*pb.WriteResponse, error)
	Delete(context.Context, *pb.DeleteRequest) (*pb.WriteResponse, error)
}

type candidate struct {
	kv         store
	key, owner string
}

// Term.Number is the version of the winning write, unchanged across renewals.
// Persist it in the same transaction as protected state to fence stale writers.
type Term struct {
	Number uint64
	ctx    context.Context
	last   atomic.Pointer[time.Time]
}

// Valid also checks elapsed monotonic time in case a paused process wakes
// before its cancellation timer runs. Call before starting new work.
func (t *Term) Valid() bool {
	return t.ctx.Err() == nil && time.Since(*t.last.Load()) < stopAfter
}

type Callback func(context.Context, *Term) error

var name = regexp.MustCompile(`^[a-zA-Z0-9_][a-zA-Z0-9_.-]{0,127}$`)

// Run blocks until ctx ends. Each term has a fresh context. The callback
// must stop and join its workers on cancellation. Returning relinquishes
// leadership and re-enters the election, including after a callback error.
func Run(ctx context.Context, service, group string, fn Callback) error {
	if !name.MatchString(service) || !name.MatchString(group) || fn == nil {
		return errors.New("master: invalid service, group or callback")
	}
	node := os.Getenv("AIRIM_NODE_ID")
	if node == "" {
		node, _ = os.Hostname()
	}
	c := candidate{kv: metakv.NewClient(os.Getenv("AIRIM_METAKV_ADDR")), key: "master/v1/" + service + "/" + group, owner: node + "/" + rand.Text()}
	c.run(ctx, fn)
	return ctx.Err()
}

func (c candidate) run(ctx context.Context, fn Callback) {
	var version uint64
	var observed time.Time
	var failed bool
	for ctx.Err() == nil {
		call, cancel := context.WithTimeout(ctx, timeout)
		current, err := c.kv.Get(call, &pb.GetRequest{Key: c.key})
		cancel()
		if err == nil {
			// Start the standby clock AFTER observing this exact version.
			if observed.IsZero() || current.Version != version {
				version, observed = current.Version, time.Now()
			}
			if !current.Exists || time.Since(observed) >= takeOver {
				start := time.Now()
				var won bool
				won, err = c.put(ctx, version+1)
				if won {
					err = c.lead(ctx, version+1, start, fn)
				}
				observed = time.Time{}
			}
		}
		if err != nil && ctx.Err() == nil && !failed {
			slog.WarnContext(ctx, "master election or callback failed", "key", c.key, "error", err)
		}
		failed = err != nil
		if !wait(ctx, poll) {
			return
		}
	}
}

func (c candidate) put(ctx context.Context, next uint64) (bool, error) {
	call, cancel := context.WithTimeout(ctx, timeout)
	defer cancel()
	r, err := c.kv.Put(call, &pb.PutRequest{Key: c.key, Value: []byte(c.owner), Version: &next})
	if err != nil {
		return false, err
	}
	if call.Err() != nil {
		return false, call.Err()
	}
	return !r.Conflict && r.Version == next, nil
}

func (c candidate) lead(parent context.Context, v uint64, start time.Time, fn Callback) error {
	ctx, cancel := context.WithCancel(parent)
	defer cancel()
	t := &Term{Number: v, ctx: ctx}
	// Measure validity from BEFORE the write, independent of other hosts' clocks.
	t.last.Store(&start)
	if !t.Valid() {
		return errors.New("master: late acquisition")
	}
	watchdog := time.AfterFunc(time.Until(start.Add(stopAfter)), cancel)
	defer watchdog.Stop()
	done := make(chan error, 1)
	slog.InfoContext(ctx, "master elected", "key", c.key, "term", v)
	go func() {
		defer cancel()
		done <- fn(ctx, t)
	}()
	var err error
	for wait(ctx, time.Until(t.last.Load().Add(renew))) {
		if !t.Valid() {
			break
		}
		at := time.Now()
		var ok bool
		ok, err = c.put(ctx, v+1)
		if err != nil || !ok || !t.Valid() {
			break
		}
		v++
		t.last.Store(&at)
		watchdog.Reset(time.Until(at.Add(stopAfter)))
	}
	if err == nil && ctx.Err() == nil {
		err = fmt.Errorf("master: lost lease at version %d", v)
	}
	cancel()
	callbackErr := <-done
	// Drain first. An unconfirmed renewal or a takeover will defeat this CAS.
	release, stop := context.WithTimeout(context.WithoutCancel(parent), timeout)
	defer stop()
	next := v + 1
	res, releaseErr := c.kv.Delete(release, &pb.DeleteRequest{Key: c.key, Version: &next})
	if releaseErr == nil && res.Conflict {
		slog.DebugContext(parent, "lease already changed", "key", c.key, "version", res.Version)
	}
	if errors.Is(callbackErr, context.Canceled) {
		callbackErr = nil
	}
	return errors.Join(err, callbackErr, releaseErr)
}

func wait(ctx context.Context, d time.Duration) bool {
	timer := time.NewTimer(d)
	defer timer.Stop()
	select {
	case <-ctx.Done():
		return false
	case <-timer.C:
		return ctx.Err() == nil
	}
}
