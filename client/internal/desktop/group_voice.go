package desktop

import (
	"context"
	"fmt"

	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
)

// Only the child which completed READY receives the short-lived media grant.
// The UI can restore the window but cannot publish, sign in or select a seat.
func (c *calls) readyVoice(ctx context.Context, g *pb.DesktopCall) (proto.Message, error) {
	route := "JoinGroupVoice"
	if g.CallId == "" {
		route = "StartGroupVoice"
	}
	req := &call.GroupVoiceRequest{GroupId: g.GroupId, CallId: g.CallId, RequestId: fmt.Sprintf("%x", randomKey()[:16])}
	r, err := c.voiceRPC(ctx, route, req)
	if err != nil {
		return nil, err
	}
	if r.GetRoom().GetGroupId() != req.GroupId || r.Room.CallId == "" || req.CallId != "" && req.CallId != r.Room.CallId || r.AccessToken == "" {
		return nil, errScope
	}
	req.CallId = r.Room.CallId
	c.voice = req
	c.voicePeople.update(r)
	c.granted = true
	if ctx.Err() != nil || c.d.ctx.Err() != nil {
		c.hangup()
		c.finish()
		return nil, errScope
	}
	c.summary()
	return &pb.DesktopCall{Action: pb.DesktopCall_GROUP_VOICE, Owner: g.Owner, GroupId: g.GroupId, CallId: req.CallId, Snapshot: encode(r)}, nil
}

func (c *calls) voiceRequest(p *connection, q *pb.InvokeRequest) (*call.GroupVoiceRequest, error) {
	req := new(call.GroupVoiceRequest)
	if c.voice == nil || !c.granted || p.peer != c.peer || q.Request == nil ||
		q.Request.UnmarshalTo(req) != nil || req.GroupId != c.voice.GroupId || req.CallId != c.voice.CallId || req.SessionToken != "" {
		return nil, errScope
	}
	req.RequestId = c.voice.RequestId
	return req, nil
}

func (c *calls) invokeVoice(ctx context.Context, p *connection, q *pb.InvokeRequest) (proto.Message, error) {
	req, err := c.voiceRequest(p, q)
	if err != nil {
		return nil, err
	}
	switch q.Route {
	case "call/RemindGroupVoice":
		if _, ok := c.voicePeople.friends[req.TargetId]; !ok || !c.voicePeople.canRemind {
			return nil, errScope
		}
	case "call/SyncGroupVoice", "call/SetGroupVoiceMic", "call/EndGroupVoice", "call/LeaveGroupVoice":
	default:
		return nil, errScope
	}
	r, err := c.voiceRPC(ctx, q.Route[5:], req)
	if err != nil {
		return nil, err
	}
	if q.Route == "call/LeaveGroupVoice" || q.Route == "call/EndGroupVoice" {
		c.finish()
	} else {
		c.voicePeople.update(r)
	}
	return voiceResponse(r)
}

func voiceResponse(r proto.Message) (proto.Message, error) {
	a, err := anypb.New(r)
	return &pb.InvokeResponse{Result: &pb.InvokeResponse_Response{Response: a}}, err
}
