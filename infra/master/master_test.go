package master

import (
	"context"
	"sync"
	"sync/atomic"
	"testing"
	"testing/synctest"
	"time"

	"github.com/nyan233/airim/infra/service/metakv/client/pb"
)

type memory struct {
	mu        sync.Mutex
	version   uint64
	owner     string
	loseReply bool
	stall     <-chan struct{}
}

func (m *memory) Get(context.Context, *pb.GetRequest) (*pb.GetResponse, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	return &pb.GetResponse{Version: m.version, Exists: m.owner != "", Value: []byte(m.owner)}, nil
}
func (m *memory) Put(_ context.Context, r *pb.PutRequest) (*pb.WriteResponse, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if r.GetVersion() != m.version+1 {
		return &pb.WriteResponse{Version: m.version, Conflict: true}, nil
	}
	m.version++
	m.owner = string(r.Value)
	if m.stall != nil && m.version == 2 {
		<-m.stall
	}
	if m.loseReply && m.version == 2 {
		return nil, context.DeadlineExceeded
	}
	return &pb.WriteResponse{Version: m.version}, nil
}

func TestWatchdogStopsWorkBeforeStalledRenewalReturns(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		resume := make(chan struct{})
		defer close(resume)
		c := candidate{&memory{stall: resume}, "key", "node"}
		ctx, stop := context.WithCancel(t.Context())
		defer stop()
		elected := make(chan *Term, 1)
		finished := make(chan struct{})
		go c.run(ctx, func(termCtx context.Context, term *Term) error {
			elected <- term
			<-termCtx.Done()
			close(finished)
			return nil
		})
		term := <-elected
		time.Sleep(stopAfter)
		synctest.Wait()
		select {
		case <-finished:
			if term.Valid() {
				t.Fatal("watchdog left the term valid")
			}
		default:
			t.Fatal("stalled renewal kept the callback alive")
		}
	})
}
func (m *memory) Delete(ctx context.Context, r *pb.DeleteRequest) (*pb.WriteResponse, error) {
	return m.Put(ctx, &pb.PutRequest{Version: r.Version})
}

func TestElectionAndHandoff(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		kv := new(memory)
		var elected, active atomic.Int32
		var stop [3]context.CancelFunc
		var leader atomic.Int32
		for i := range stop {
			ctx, cancel := context.WithCancel(t.Context())
			stop[i] = cancel
			defer cancel()
			go candidate{kv, "key", "same-node"}.run(ctx, func(ctx context.Context, term *Term) error {
				if active.Add(1) != 1 || !term.Valid() {
					t.Error("overlapping or expired term")
				}
				defer active.Add(-1)
				leader.Store(int32(i))
				elected.Add(1)
				<-ctx.Done()
				if term.Valid() {
					t.Error("term valid after cancellation")
				}
				return nil
			})
		}
		time.Sleep(2*takeOver + time.Millisecond)
		synctest.Wait()
		if elected.Load() != 1 {
			t.Fatal("expected one stable leader")
		}
		last := leader.Load()
		stop[last]()
		time.Sleep(poll)
		synctest.Wait()
		if elected.Load() != 2 || leader.Load() == last {
			t.Fatal("released key not taken over")
		}
	})
}

func TestLostReplyAndLateRelease(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		kv := &memory{loseReply: true}
		old, stop := context.WithCancel(t.Context())
		defer stop()
		drain := make(chan struct{})
		done := make(chan struct{})
		go func() {
			defer close(done)
			candidate{kv, "key", "old"}.run(old, func(ctx context.Context, term *Term) error {
				<-ctx.Done()
				if term.Valid() {
					t.Error("expired term still valid")
				}
				<-drain
				return nil
			})
		}()
		synctest.Wait()
		other, cancel := context.WithCancel(t.Context())
		defer cancel()
		var n atomic.Uint64
		go candidate{kv, "key", "new"}.run(other, func(ctx context.Context, term *Term) error {
			n.Store(term.Number)
			<-ctx.Done()
			return nil
		})
		time.Sleep(renew + takeOver - time.Second)
		if n.Load() != 0 {
			t.Error("took over too soon")
		}
		time.Sleep(2 * poll)
		synctest.Wait()
		if n.Load() != 3 {
			t.Error("did not recover unknown write")
		}
		stop()
		close(drain)
		<-done
		state, _ := kv.Get(other, nil)
		if string(state.Value) != "new" {
			t.Fatal("stale release erased successor")
		}
	})
}
