package desktop

import (
	"context"
	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
	"testing"
)

func TestGroupVoiceProcessScope(t *testing.T) {
	if uiRoutes["call/StartGroupVoice"] || uiRoutes["call/JoinGroupVoice"] || uiRoutes["call/SetGroupVoiceMic"] || !uiRoutes["call/GetGroupVoice"] {
		t.Fatal("renderer route scope")
	}
	ctrl := &connection{ctx: t.Context(), events: make(chan *frame, 4)}
	d := &device{ctx: t.Context()}
	c := &calls{peer: 4, h: &host{ui: &child{control: ctrl, ready: true}}, d: d}
	c.consent = &pb.DesktopCall{Action: pb.DesktopCall_GROUP_VOICE, GroupId: "group", Owner: 7}
	var seat, left string
	c.voiceRPC = func(ctx context.Context, route string, q *call.GroupVoiceRequest) (*call.GroupVoiceResponse, error) {
		if route == "StartGroupVoice" {
			seat = q.RequestId
		}
		if route == "LeaveGroupVoice" {
			left = q.RequestId
		}
		if seat == "" || seat != q.RequestId {
			t.Fatal("incorrect seat")
		}
		return &call.GroupVoiceResponse{Room: &call.GroupVoice{GroupId: q.GroupId, CallId: "active"}, AccessToken: "media-test"}, nil
	}
	grant, err := c.ready(t.Context())
	if err != nil || len(grant.(*pb.DesktopCall).Snapshot) == 0 {
		t.Fatal("missing grant", err)
	}
	var summary pb.DesktopCall
	if err := proto.Unmarshal((<-ctrl.events).Payload, &summary); err != nil || summary.GroupId != "group" || summary.CallId != "active" || len(summary.Snapshot) != 0 {
		t.Fatal("unsafe UI summary")
	}
	invoke := func(peer uint64, id, route string) error {
		a, _ := anypb.New(&call.GroupVoiceRequest{GroupId: "group", CallId: id})
		_, err := c.invoke(t.Context(), &connection{peer: peer}, &pb.InvokeRequest{Route: route, Request: a})
		return err
	}
	if invoke(3, "active", "call/SyncGroupVoice") == nil || invoke(4, "other", "call/SyncGroupVoice") == nil || invoke(4, "active", "call/JoinGroupVoice") == nil {
		t.Fatal("unscoped renderer")
	}
	if err := invoke(4, "active", "call/SyncGroupVoice"); err != nil {
		t.Fatal(err)
	}
	c.departed(4)
	if c.voice != nil || c.busy() || left != seat {
		t.Fatal("call process exit leaked a seat")
	}
}
