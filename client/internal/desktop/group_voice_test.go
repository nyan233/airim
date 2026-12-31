package desktop

import (
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/client/internal/binding"
	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
)

// Exercise the desktop dispatcher, paged store, resident Go runtime and gateway
// codec. Only the two renderer connections and the HTTP server are fixtures.
func TestGroupVoiceProcessScope(t *testing.T) {
	const group = "g_11111111111111111111111111111111"
	const id = "22222222222222222222222222222222"
	requests := make(chan string, 8)
	mux := http.NewServeMux()
	mux.HandleFunc("/api/call/", func(w http.ResponseWriter, r *http.Request) {
		op := strings.TrimPrefix(r.URL.Path, "/api/call/")
		data, err := io.ReadAll(r.Body)
		var q call.GroupVoiceRequest
		if err != nil || jjs.Unmarshal(data, &q) != nil || q.SessionToken != "" || r.Header.Get("IM_SESSION_ID") != "fixture" || q.GroupId != group {
			t.Error("incorrect host credentials or group")
			w.WriteHeader(400)
			return
		}
		out := &call.GroupVoiceResponse{Capacity: 50}
		if op != "GetGroupVoice" {
			requests <- op + "/" + q.RequestId
			out.Room = &call.GroupVoice{GroupId: group, CallId: id}
			if op == "StartGroupVoice" {
				out.AccessToken = "media-test"
			} else if q.CallId != id {
				t.Error("incorrect room")
			}
		}
		b, err := jjs.Marshal(out)
		if err != nil {
			t.Error(err)
		}
		w.Header().Set("Content-Type", "application/json")
		w.Write(b)
	})
	srv := httptest.NewServer(mux)
	defer srv.Close()
	s := testStore(t)
	s.header.GatewayEndpoint = srv.URL
	s.header.Session.ExpiresAt = time.Now().Unix() + 300
	opts, err := s.options()
	if err != nil {
		t.Fatal(err)
	}
	cl, err := binding.OpenResident(srv.URL, opts)
	if err != nil {
		t.Fatal(err)
	}
	defer cl.Close()

	ctrl := &connection{ctx: t.Context(), events: make(chan *frame, 4)}
	ui := &connection{role: pb.DesktopHello_DATA, peer: 1}
	childConn := &connection{role: pb.DesktopHello_CALL_CONTROL, peer: 4}
	h := &host{ctx: t.Context(), ui: &child{control: ctrl, ready: true}}
	d := &device{ctx: t.Context(), store: s, client: cl}
	h.current.Store(d)
	c := newCalls(h, d)
	d.calls = c
	c.peer = childConn.peer
	c.consent = &pb.DesktopCall{Action: pb.DesktopCall_GROUP_VOICE, GroupId: group, Owner: 7}
	invoke := func(p *connection, cid, route string) error {
		a, _ := anypb.New(&call.GroupVoiceRequest{GroupId: group, CallId: cid})
		_, err := h.handle(t.Context(), p, &frame{MethodId: pb.DesktopMethod_INVOKE, Payload: encode(&pb.InvokeRequest{Route: "call/" + route, Request: a})})
		return err
	}
	if err := invoke(ui, "", "GetGroupVoice"); err != nil {
		t.Fatal(err)
	}
	if invoke(ui, "", "StartGroupVoice") == nil || invoke(ui, id, "JoinGroupVoice") == nil || invoke(childConn, id, "SyncGroupVoice") == nil {
		t.Fatal("media admission before READY")
	}
	grant, err := h.handle(t.Context(), childConn, &frame{MethodId: pb.DesktopMethod_CALL, Payload: encode(&pb.DesktopCall{Action: pb.DesktopCall_READY})})
	var response call.GroupVoiceResponse
	if err != nil || proto.Unmarshal(grant.(*pb.DesktopCall).Snapshot, &response) != nil || response.AccessToken != "media-test" {
		t.Fatal("missing grant", err)
	}
	var summary pb.DesktopCall
	if len(ctrl.events) != 1 || proto.Unmarshal((<-ctrl.events).Payload, &summary) != nil || summary.GroupId != group || summary.CallId != id || len(summary.Snapshot) != 0 {
		t.Fatal("unsafe UI summary")
	}
	other := &connection{role: pb.DesktopHello_CALL_CONTROL, peer: 3}
	if invoke(other, id, "SyncGroupVoice") == nil || invoke(childConn, "other", "SyncGroupVoice") == nil || invoke(childConn, id, "JoinGroupVoice") == nil || invoke(ui, id, "SetGroupVoiceMic") == nil {
		t.Fatal("unscoped renderer")
	}
	seat := c.voice.RequestId
	if err := invoke(childConn, id, "SyncGroupVoice"); err != nil {
		t.Fatal(err)
	}
	if err := invoke(childConn, id, "SetGroupVoiceMic"); err != nil {
		t.Fatal(err)
	}
	c.departed(childConn.peer)
	if c.voice != nil || c.busy() || len(seat) != 32 || len(requests) != 4 {
		t.Fatal("call process exit leaked a seat or missed a gateway request")
	}
	for _, op := range []string{"StartGroupVoice", "SyncGroupVoice", "SetGroupVoiceMic", "LeaveGroupVoice"} {
		if <-requests != op+"/"+seat {
			t.Fatal("wrong operation or seat", op)
		}
	}
}
