package desktop

import (
	"context"
	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
	mqtt "github.com/nyan233/airim/client/pb/mqtt"
	"google.golang.org/protobuf/proto"
	"testing"
	"time"
)

func ringing() *call.Call {
	return &call.Call{CallId: "1234567890abcdef1234567890abcdef", CallerId: 8, CalleeId: 7, Phase: call.Phase_RINGING, ExpiresAtMs: time.Now().Add(25 * time.Second).UnixMilli(), Version: 1, Generation: 1}
}
func invite(v *call.Call) *pb.RuntimeEvent {
	return &pb.RuntimeEvent{Notification: &mqtt.Notification{EventType: "call.invite", Payload: encode(&call.Update{Call: v})}}
}
func TestForegroundCallSummaryPreservesExpiry(t *testing.T) {
	control := &connection{ctx: t.Context(), events: make(chan *frame, 1)}
	v := ringing()
	v.RecoveryId = "private-control-data"
	c := &calls{h: &host{ui: &child{control: control, ready: true}}, current: v}
	c.summary()
	var summary pb.DesktopCall
	var shown call.Call
	if err := proto.Unmarshal((<-control.events).Payload, &summary); err != nil {
		t.Fatal(err)
	}
	if err := proto.Unmarshal(summary.Snapshot, &shown); err != nil {
		t.Fatal(err)
	}
	if shown.ExpiresAtMs != v.ExpiresAtMs || shown.CallId != v.CallId || shown.RecoveryId != "" {
		t.Fatal("incomplete or overprivileged foreground call summary")
	}
}

func TestCallConsentAndTerminal(t *testing.T) {
	h := &host{}
	d := &device{ctx: context.Background(), store: testStore(t), support: t.TempDir()}
	c := newCalls(h, d)
	v := ringing()
	present, ack, quiet, accept := 0, 0, 0, 0
	c.ring = func(id string, title callCard) bool { present++; return present > 1 }
	c.silence = func(id string) { quiet++ }
	c.rpc = func(_ context.Context, method string, request proto.Message) (*call.CallResponse, error) {
		if method == "Sync" && request.(*call.SyncRequest).Ringing {
			ack++
		}
		if method == "Accept" {
			accept++
		}
		return &call.CallResponse{Update: &call.Update{Call: proto.CloneOf(v)}}, nil
	}
	c.event(invite(v))
	if ack > 0 {
		t.Fatal("acknowledged an unshown alert")
	}
	c.event(invite(v))
	c.event(invite(v))
	if ack != 1 || accept != 0 || present != 2 || h.ui != nil || h.call != nil {
		t.Fatal(ack, accept, present)
	}
	c.consent = &pb.DesktopCall{Action: pb.DesktopCall_ANSWER, CallId: v.CallId}
	v.Phase = call.Phase_ENDED
	if _, err := c.ready(d.ctx); err == nil || accept != 0 || quiet != 1 {
		t.Fatal("answered cancelled call", err)
	}
	v.Phase = call.Phase_RINGING
	c.event(invite(v))
	if c.current != nil || present != 2 {
		t.Fatal("late delivery revived a call")
	}
}
func TestDeviceAlerts(t *testing.T) {
	d := &device{ctx: context.Background(), store: testStore(t), support: t.TempDir()}
	h := &host{}
	a := newAlerts(h, d)
	shown, cleared := 0, 0
	a.prefs = func(_ *pb.StoreChat) bool { return true }
	a.notify = func(ref string, text presentation) bool { shown++; return true }
	a.remove = func(string) { cleared++ }
	commitNotice(t, d)
	e := &pb.RuntimeEvent{Kind: pb.EventKind_REALTIME_NOTICE, PeerId: 8, MessageId: 1}
	h.foreground.Store(time.Now().Add(time.Second).UnixMilli())
	a.present(e)
	if shown != 0 {
		t.Fatal("foreground duplicate")
	}
	h.foreground.Store(0)
	a.present(e)
	a.present(e)
	if shown != 1 || h.ui != nil {
		t.Fatal("duplicate notice or UI wake")
	}
	if _, err := d.store.db.Exec("UPDATE message_row SET unread=0"); err != nil {
		t.Fatal(err)
	}
	a.reconcile(false)
	if cleared != 1 {
		t.Fatal("read alert not withdrawn")
	}
}
