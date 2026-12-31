package desktop

import (
	"context"
	"testing"
	"time"

	"github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestUIEventCoalescingKeepsLifecycle(t *testing.T) {
	conn := &connection{ctx: context.Background(), events: make(chan *frame, 8), refresh: make(chan struct{}, 1)}
	state := &pb.RuntimeEvent{Kind: pb.EventKind_STATE}
	conn.event(pb.DesktopMethod_RUNTIME_EVENT, state)
	conn.event(pb.DesktopMethod_RUNTIME_EVENT, state)
	conn.event(pb.DesktopMethod_RUNTIME_EVENT, &pb.RuntimeEvent{Kind: pb.EventKind_CONNECTED})
	if len(conn.events) != 3 {
		t.Fatalf("connected event was coalesced: queued=%d", len(conn.events))
	}
	conn.event(pb.DesktopMethod_RUNTIME_EVENT, state)
	select {
	case <-conn.refresh:
	default:
		t.Fatal("coalesced chat event did not schedule a state refresh")
	}
	if len(conn.events) != 3 {
		t.Fatalf("chat event was not coalesced: queued=%d", len(conn.events))
	}
	conn.event(pb.DesktopMethod_RUNTIME_EVENT, &pb.RuntimeEvent{Kind: pb.EventKind_DISCONNECTED})
	conn.event(pb.DesktopMethod_RUNTIME_EVENT, &pb.RuntimeEvent{Kind: pb.EventKind_ERROR})
	if len(conn.events) != 5 {
		t.Fatalf("lifecycle or error event was coalesced: queued=%d", len(conn.events))
	}
	want := []pb.EventKind{pb.EventKind_STATE, pb.EventKind_STATE, pb.EventKind_CONNECTED, pb.EventKind_DISCONNECTED, pb.EventKind_ERROR}
	for i, kind := range want {
		f := <-conn.events
		e := new(pb.RuntimeEvent)
		if err := proto.Unmarshal(f.Payload, e); err != nil || e.GetKind() != kind {
			t.Fatalf("frame %d: kind=%v err=%v, want %v", i, e.GetKind(), err, kind)
		}
	}
}

func TestLifecycleReplacesQueuedHintWhenFull(t *testing.T) {
	conn := &connection{ctx: context.Background(), events: make(chan *frame, 2), refresh: make(chan struct{}, 1)}
	state := &pb.RuntimeEvent{Kind: pb.EventKind_STATE}
	conn.event(pb.DesktopMethod_RUNTIME_EVENT, state)
	conn.event(pb.DesktopMethod_RUNTIME_EVENT, state)
	connected := &pb.RuntimeEvent{Kind: pb.EventKind_CONNECTED}
	conn.event(pb.DesktopMethod_RUNTIME_EVENT, connected)
	want := []pb.EventKind{pb.EventKind_STATE, pb.EventKind_CONNECTED}
	if len(conn.events) != len(want) {
		t.Fatalf("queued=%d, want %d", len(conn.events), len(want))
	}
	for i, kind := range want {
		e := new(pb.RuntimeEvent)
		if err := proto.Unmarshal((<-conn.events).Payload, e); err != nil || e.GetKind() != kind {
			t.Fatalf("frame %d: kind=%v err=%v, want %v", i, e.GetKind(), err, kind)
		}
	}
}

func TestReadyReplaysConnectionStatus(t *testing.T) {
	ctx, cancel := context.WithCancel(t.Context())
	defer cancel()
	h := &host{ctx: ctx, cancel: cancel}
	d := &device{ctx: ctx, store: testStore(t)}
	h.current.Store(d)
	d.calls = newCalls(h, d)
	for _, online := range []bool{true, false} {
		conn := &connection{ctx: ctx, events: make(chan *frame, 8), refresh: make(chan struct{}, 1)}
		h.ui = &child{control: conn}
		d.online.Store(online)
		if _, err := h.window(conn, &pb.DesktopWindow{Action: pb.DesktopWindow_READY}); err != nil {
			t.Fatal(err)
		}
		var kinds []pb.EventKind
		deadline := time.After(2 * time.Second)
		for len(kinds) == 0 || kinds[len(kinds)-1] != pb.EventKind_STATE {
			select {
			case f := <-conn.events:
				if f.MethodId != pb.DesktopMethod_RUNTIME_EVENT {
					continue
				}
				e := new(pb.RuntimeEvent)
				if err := proto.Unmarshal(f.Payload, e); err != nil {
					t.Fatal(err)
				}
				kinds = append(kinds, e.GetKind())
			case <-deadline:
				t.Fatalf("online=%v: missing state after READY, got %v", online, kinds)
			}
		}
		if online {
			if len(kinds) != 2 || kinds[0] != pb.EventKind_CONNECTED || kinds[1] != pb.EventKind_STATE {
				t.Fatalf("online READY events = %v, want [CONNECTED STATE]", kinds)
			}
		} else if len(kinds) != 1 || kinds[0] != pb.EventKind_STATE {
			t.Fatalf("offline READY events = %v, want [STATE]", kinds)
		}
	}
}
