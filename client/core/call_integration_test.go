//go:build integration

package core_test

import (
	"context"
	"crypto/rand"
	"fmt"
	"os"
	"testing"
	"time"

	"github.com/nyan233/airim/client/core"
	clientpb "github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/service/call/client/pb"
	contact "github.com/nyan233/airim/service/contact/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

// TestComposeCall uses two disposable users, real gateway sessions and the
// authenticated device topics. No microphone, camera or external TURN required.
func TestComposeCall(t *testing.T) {
	codes := invitationCodes(t, 2)
	ctx, cancel := context.WithTimeout(t.Context(), 50*time.Second)
	defer cancel()
	g, err := core.NewGateway(os.Getenv("AIRIM_TEST_GATEWAY_URL"))
	if err != nil {
		t.Fatal(err)
	}
	open := func(i int) *core.Runtime {
		t.Helper()
		r, err := core.NewRuntime(g, nil)
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() { r.Close() })
		r.Start(ctx)
		if err = r.Register(ctx, fmt.Sprintf("rtc_%x", time.Now().UnixNano()), rand.Text(), "rtc", codes[i]); err != nil {
			t.Fatal(err)
		}
		for {
			select {
			case e := <-r.Events():
				if e.Kind == clientpb.EventKind_CONNECTED {
					return r
				}
			case <-ctx.Done():
				t.Fatal("MQTT connection timeout")
			}
		}
	}
	a, b := open(0), open(1)
	invoke := func(r *core.Runtime, route string, req proto.Message) proto.Message {
		t.Helper()
		out, err := r.Invoke(ctx, req, route)
		if err != nil {
			t.Fatalf("%s: %v", route, err)
		}
		return out
	}
	from, to := a.Snapshot().Session.Profile.Id, b.Snapshot().Session.Profile.Id
	rel := invoke(a, "contact/Apply", &contact.ApplyRequest{ContactId: to, RequestId: "rtc-integration"}).(*contact.ContactResponse)
	invoke(b, "contact/Respond", &contact.RespondRequest{PeerId: from, ApplicationVersion: rel.Contact.ApplicationVersion, Accept: true})
	start := invoke(a, "call/Invite", &call.InviteRequest{PeerId: to, Video: true, RequestId: "rtc-integration-01"}).(*call.CallResponse)
	id := start.Update.Call.CallId
	await := func(r *core.Runtime, kind string) *call.Update {
		t.Helper()
		timer := time.NewTimer(6 * time.Second)
		defer timer.Stop()
		for {
			select {
			case e := <-r.CallEvents():
				if e.GetNotification().GetEventType() != kind {
					continue
				}
				u := &call.Update{}
				if err := proto.Unmarshal(e.Notification.Payload, u); err != nil {
					t.Fatal(err)
				}
				if u.GetCall().GetCallId() != id {
					t.Fatal("wrong call")
				}
				return u
			case <-timer.C:
				t.Fatal("missing", kind)
			}
		}
	}
	await(b, "call.invite")
	action := &call.ActionRequest{CallId: id}
	invoke(b, "call/Accept", action)
	await(a, "call.accepted")
	signal := func(src, dst *core.Runtime, kind call.SignalKind) {
		data := &call.Signal{Generation: 1, Seq: 1, Kind: kind, Sdp: "v=0\r\n"}
		invoke(src, "call/Signal", &call.SignalRequest{CallId: id, Signal: data})
		u := await(dst, "call.signal")
		if len(u.Signals) != 1 || !proto.Equal(u.Signals[0], data) {
			t.Fatal("signal corrupted")
		}
	}
	signal(a, b, call.SignalKind_OFFER)
	signal(b, a, call.SignalKind_ANSWER)
	q := &call.SyncRequest{CallId: id, Connected: true, Generation: 1}
	invoke(a, "call/Sync", q)
	invoke(b, "call/Sync", q)
	invoke(a, "call/Hangup", action)
	await(b, "call.ended")
	for range 20 {
		history := invoke(b, "message/History", &msg.HistoryRequest{PeerId: from, Limit: 10}).(*msg.PageResponse)
		if len(history.Messages) > 0 {
			c := history.Messages[0].Content.GetCall()
			if len(history.Messages) != 1 || c.GetCallId() != id || c.GetResult() != "COMPLETED" {
				t.Fatal("unexpected call history")
			}
			return
		}
		time.Sleep(300 * time.Millisecond)
	}
	t.Fatal("missing call record")
}
