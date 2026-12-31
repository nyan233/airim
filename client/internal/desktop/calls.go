package desktop

import (
	"context"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sync"
	"time"

	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
)

type calls struct {
	mu                  sync.Mutex
	d                   *device
	h                   *host
	refresh             chan struct{}
	rpc                 func(context.Context, string, proto.Message) (*call.CallResponse, error)
	ring                func(string, callCard) bool
	hidden              bool
	stage               callStage
	presented, appAlert bool
	silence             func(string)
	current             *call.Call
	voice               *call.GroupVoiceRequest
	voicePeople         voiceDirectory
	voiceRPC            func(context.Context, string, *call.GroupVoiceRequest) (*call.GroupVoiceResponse, error)
	alarm               string
	lastEnded           string
	deadline            time.Time
	consent             *pb.DesktopCall
	peer                uint64
	granted             bool
}

func newCalls(h *host, d *device) *calls {
	c := &calls{d: d, h: h, refresh: make(chan struct{}, 1), ring: h.shell.ring, silence: h.shell.silence}
	c.voiceRPC = func(ctx context.Context, route string, q *call.GroupVoiceRequest) (*call.GroupVoiceResponse, error) {
		v, err := d.client.Runtime().Invoke(ctx, q, "call/"+route)
		if err != nil {
			return nil, err
		}
		return v.(*call.GroupVoiceResponse), nil
	}
	c.rpc = func(ctx context.Context, route string, q proto.Message) (*call.CallResponse, error) {
		v, err := d.client.Runtime().Invoke(ctx, q, "call/"+route)
		if err != nil {
			return nil, err
		}
		return v.(*call.CallResponse), nil
	}
	return c
}
func (c *calls) busy() bool {
	c.mu.Lock()
	defer c.mu.Unlock()
	// Group voice has a separate window. The foreground chat stays readable.
	return c.current != nil || (c.consent != nil && c.consent.Action != pb.DesktopCall_GROUP_VOICE)
}
func (c *calls) wake() {
	select {
	case c.refresh <- struct{}{}:
	default:
	}
}
func (c *calls) run() {
	t := time.NewTicker(3 * time.Second)
	defer t.Stop()
	c.wake()
	for {
		select {
		case <-c.d.ctx.Done():
			return
		case <-t.C:
			c.mu.Lock()
			if c.current != nil && !c.granted {
				c.sync(c.current.CallId)
			}
			c.mu.Unlock()
		case <-c.refresh:
			c.mu.Lock()
			if c.granted {
				c.resync()
			} else {
				c.sync(c.current.GetCallId())
			}
			c.mu.Unlock()
		case e, ok := <-c.d.client.Runtime().CallEvents():
			if !ok {
				return
			}
			c.mu.Lock()
			c.event(e)
			c.mu.Unlock()
		}
	}
}
func (c *calls) resync() {
	if c.voice != nil {
		return
	}
	c.h.callEvent(pb.DesktopMethod_CALL_EVENT, &pb.RuntimeEvent{Detail: "call.resync"})
}
func (c *calls) event(e *pb.RuntimeEvent) {
	n := e.Notification
	if n.GetEventType() == "call.group_voice" {
		if !c.d.paused() && len(n.Payload) == 34 {
			c.h.uiEvent(pb.DesktopMethod_RUNTIME_EVENT, e)
		}
		return
	}
	if c.voice != nil || c.consent.GetAction() == pb.DesktopCall_GROUP_VOICE {
		return
	}
	if n.GetEventType() == "call.resync" {
		c.wake()
		return
	}
	u := new(call.Update)
	if proto.Unmarshal(n.GetPayload(), u) != nil || u.Call == nil {
		return
	}
	v := u.Call
	if v.CallId == "" || v.CallId == c.lastEnded || c.current != nil && v.CallId != c.current.CallId {
		return
	}
	if u.AnsweredElsewhere || v.Phase == call.Phase_ENDED {
		if c.current != nil {
			c.endCard(v, u.AnsweredElsewhere)
			c.finish()
		} else {
			c.lastEnded = v.CallId
		}
		return
	}
	if c.granted {
		if v.Version >= c.current.Version {
			c.current = v
			c.refreshCard()
		}
		if proto.Size(e) > controlLimit-128 {
			c.resync()
		} else {
			c.h.callEvent(pb.DesktopMethod_CALL_EVENT, e)
		}
		return
	}
	c.sync(v.CallId)
}
func (c *calls) sync(id string) {
	owner, session, _ := c.d.store.identity()
	if session.GetSessionToken() == "" || c.expired() {
		return
	}
	r, err := c.rpc(c.d.ctx, "Sync", &call.SyncRequest{CallId: id})
	if err != nil {
		c.expired()
		return
	}
	v := r.GetUpdate().GetCall()
	if v == nil || v.CallId == "" || v.CallId == c.lastEnded || id != "" && id != v.CallId || v.CalleeId != owner || v.Phase != call.Phase_RINGING || r.Update.AnsweredElsewhere || v.ExpiresAtMs <= time.Now().UnixMilli() {
		if c.current != nil {
			c.endCard(v, r.GetUpdate().GetAnsweredElsewhere())
			c.finish()
		}
		return
	}
	if c.current != nil && v.Version < c.current.Version {
		return
	}
	if c.current == nil {
		c.deadline = time.Now().Add(min(30*time.Second, time.Until(time.UnixMilli(v.ExpiresAtMs))))
		time.AfterFunc(time.Until(c.deadline), func() {
			c.mu.Lock()
			defer c.mu.Unlock()
			if c.current.GetCallId() == v.CallId {
				c.expired()
			}
		})
	}
	fresh := c.current == nil
	c.current = v
	if fresh {
		c.summary()
		if c.h.foreground.Load() > time.Now().UnixMilli() {
			// Give the foreground overlay one frame to claim presentation.
			time.AfterFunc(500*time.Millisecond, func() {
				c.mu.Lock()
				defer c.mu.Unlock()
				if c.current.GetCallId() == v.CallId && !c.appAlert {
					c.presentIncoming()
				}
			})
			return
		}
	}
	c.presentIncoming()
}

func (c *calls) presentIncoming() {
	if c.current == nil || c.granted || c.consent != nil || c.expired() || c.alarm != "" || c.appAlert || c.d.paused() {
		return
	}
	ref := fmt.Sprintf("%x", randomKey()[:16])
	if !c.ring(ref, c.card(incoming, "")) {
		return
	}
	c.alarm = ref
	c.acknowledge()
}

func (c *calls) acknowledge() {
	v := c.current
	if v == nil || c.presented {
		return
	}
	// ringing=true acknowledges an actual presentation, never an MQTT receipt.
	reply, err := c.rpc(c.d.ctx, "Sync", &call.SyncRequest{CallId: v.CallId, Ringing: true})
	c.presented = err == nil
	if err == nil && (reply.GetUpdate().GetAnsweredElsewhere() || reply.GetUpdate().GetCall().GetPhase() != call.Phase_RINGING) {
		c.finish()
	}
}
func (c *calls) expired() bool {
	if c.current != nil && !c.granted && !c.deadline.IsZero() && !time.Now().Before(c.deadline) {
		c.finish()
		return true
	}
	return false
}
func (c *calls) summary() {
	s := &pb.DesktopCall{}
	if c.voice != nil {
		s.Action = pb.DesktopCall_GROUP_VOICE
		s.GroupId = c.voice.GroupId
		s.CallId = c.voice.CallId
	}
	if v := c.current; v != nil {
		// The shared foreground controller checks expiry before ringing or
		// accepting. Never forward SDP, recovery tokens or ICE configuration.
		s.Snapshot = encode(&call.Call{
			CallId: v.CallId, CallerId: v.CallerId, CalleeId: v.CalleeId,
			Video: v.Video, Phase: v.Phase, ExpiresAtMs: v.ExpiresAtMs,
		})
	}
	c.h.uiEvent(pb.DesktopMethod_CALL, s)
}
func (c *calls) quiet() {
	if c.alarm != "" {
		c.silence(c.alarm)
		c.alarm = ""
	}
}
func (c *calls) finish() {
	c.quiet()
	if c.current != nil {
		c.lastEnded = c.current.CallId
	}
	if c.peer != 0 {
		c.h.callEvent(pb.DesktopMethod_CALL, &pb.DesktopCall{Action: pb.DesktopCall_END})
	}
	c.deadline = time.Time{}
	c.hidden = false
	c.presented, c.appAlert = false, false
	c.current = nil
	c.voice = nil
	c.voicePeople = voiceDirectory{}
	c.peer = 0
	c.consent = nil
	c.granted = false
	c.summary()
}
func (c *calls) close() { c.mu.Lock(); defer c.mu.Unlock(); c.hangup(); c.finish() }
func (c *calls) hangup() {
	if c.voice != nil {
		ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
		defer cancel()
		_, _ = c.voiceRPC(ctx, "LeaveGroupVoice", c.voice)
		c.granted = false
		return
	}
	if !c.granted || c.current == nil {
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	c.rpc(ctx, "Hangup", &call.ActionRequest{CallId: c.current.CallId})
	c.granted = false
}
func (c *calls) departed(peer uint64) {
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.peer != peer {
		return
	}
	if c.granted {
		c.hangup()
		c.finish()
	} else {
		c.consent = nil
		c.peer = 0
		c.summary()
		if c.current != nil && !c.expired() && c.alarm != "" && !c.d.paused() {
			c.h.shell.updateCard(c.alarm, c.card(incoming, ""))
		}
	}
}
func (c *calls) answer(ref string) {
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.expired() || c.consent != nil || ref == "" || ref != c.alarm || c.current == nil {
		return
	}
	v := c.current
	if !c.d.paused() && c.launch(&pb.DesktopCall{Action: pb.DesktopCall_ANSWER, Owner: v.CalleeId, Peer: v.CallerId, CallId: v.CallId, Video: v.Video}) == nil {
		c.h.shell.updateCard(c.alarm, c.card(answering, ""))
	}
}
func (c *calls) reject(ref string) {
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.expired() || ref == "" || ref != c.alarm || c.current == nil || c.granted || c.consent != nil || c.d.paused() {
		return
	}
	if _, err := c.rpc(c.d.ctx, "Reject", &call.ActionRequest{CallId: c.current.CallId}); err == nil {
		c.finish()
	} else {
		c.wake()
	}
}
func (c *calls) launch(v *pb.DesktopCall) error {
	c.h.mu.Lock()
	defer c.h.mu.Unlock()
	if c.h.call != nil || c.d.ctx.Err() != nil {
		return errScope
	}
	if err := c.h.spawn(true); err != nil {
		return err
	}
	c.peer = c.h.call.peer
	c.consent = v
	peer := c.peer
	time.AfterFunc(10*time.Second, func() {
		c.mu.Lock()
		defer c.mu.Unlock()
		if c.peer == peer && !c.granted {
			c.consent = nil
			c.h.callEvent(pb.DesktopMethod_CALL, &pb.DesktopCall{Action: pb.DesktopCall_END})
		}
	})
	return nil
}

func (c *calls) command(ctx context.Context, p *connection, v *pb.DesktopCall) (proto.Message, error) {
	c.mu.Lock()
	defer c.mu.Unlock()
	owner, session, _ := c.d.store.identity()
	if owner == 0 || session.GetSessionToken() == "" {
		return nil, errScope
	}
	if p.role == pb.DesktopHello_CONTROL {
		switch v.Action {
		case pb.DesktopCall_STATUS:
			if v.CallId != "" {
				if !c.eligible(v.CallId, owner) {
					return nil, errScope
				}
				c.quiet()
				c.appAlert = true
				c.acknowledge()
				if c.current != nil && !c.d.paused() {
					return &pb.DesktopCall{State: "ring"}, nil
				}
				return nil, nil
			}
			c.summary()
			return nil, nil
		case pb.DesktopCall_ANSWER, pb.DesktopCall_REJECT:
			if !c.eligible(v.CallId, owner) {
				return nil, errScope
			}
			if v.Action == pb.DesktopCall_ANSWER {
				return nil, c.launch(&pb.DesktopCall{Action: v.Action, Owner: owner, Peer: c.current.CallerId, Video: c.current.Video, CallId: c.current.CallId, State: "in-app"})
			}
			_, err := c.rpc(ctx, "Reject", &call.ActionRequest{CallId: v.CallId})
			if err == nil {
				c.finish()
			}
			return nil, err
		case pb.DesktopCall_RETURN:
			w := &pb.DesktopWindow{}
			if v.State == "voice-invite" && c.voice != nil && v.GroupId == c.voice.GroupId && v.CallId == c.voice.CallId && c.voicePeople.canRemind {
				w.Reference = v.State
			}
			c.h.callEvent(pb.DesktopMethod_WINDOW, w)
			return nil, nil
		case pb.DesktopCall_GROUP_VOICE:
			if c.current != nil || c.consent != nil || len(v.GroupId) != 34 || (v.CallId != "" && len(v.CallId) != 32) {
				return nil, errScope
			}
			return nil, c.launch(&pb.DesktopCall{Action: v.Action, Owner: owner, GroupId: v.GroupId, CallId: v.CallId})
		case pb.DesktopCall_DIAL:
			if c.current != nil || c.consent != nil || v.Peer <= 0 || v.Peer == owner {
				return nil, errScope
			}
			return nil, c.launch(&pb.DesktopCall{Action: v.Action, Owner: owner, Peer: v.Peer, Video: v.Video})
		}
	}
	if p.role != pb.DesktopHello_CALL_CONTROL || v.Action != pb.DesktopCall_READY || p.peer != c.peer || c.consent == nil || c.granted || c.expired() {
		return nil, errScope
	}
	return c.ready(ctx)
}

func (c *calls) eligible(id string, owner int64) bool {
	return c.h.foreground.Load() > time.Now().UnixMilli() && !c.granted && c.consent == nil && !c.expired() && c.current != nil && c.current.CalleeId == owner && c.current.CallId == id && c.current.Phase == call.Phase_RINGING
}
func (c *calls) focus() {
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.current == nil || c.granted || c.consent != nil {
		return
	}
	if c.h.foreground.Load() > time.Now().UnixMilli() {
		c.summary()
		return
	}
	c.appAlert = false
	c.presentIncoming()
}
func (c *calls) ready(ctx context.Context) (proto.Message, error) {
	g := c.consent
	if g.Action == pb.DesktopCall_GROUP_VOICE {
		return c.readyVoice(ctx, g)
	}
	var r *call.CallResponse
	var err error
	if g.Action == pb.DesktopCall_ANSWER {
		checked, e := c.rpc(ctx, "Sync", &call.SyncRequest{CallId: g.CallId})
		if e != nil {
			return nil, e
		}
		live := checked.GetUpdate().GetCall()
		if live == nil || live.CallId != g.CallId || live.CallerId != g.Peer || live.CalleeId != g.Owner || live.Phase != call.Phase_RINGING || checked.Update.AnsweredElsewhere || live.ExpiresAtMs <= time.Now().UnixMilli() {
			c.finish()
			return nil, errScope
		}
		if c.consent != g || c.current == nil || c.expired() || ctx.Err() != nil || g.State != "in-app" && c.d.paused() {
			return nil, errScope
		}
		r, err = c.rpc(ctx, "Accept", &call.ActionRequest{CallId: g.CallId, RecoverySupported: true})
		if err != nil {
			r, err = c.rpc(c.d.ctx, "Sync", &call.SyncRequest{CallId: g.CallId})
		}
	} else {
		req := &call.InviteRequest{PeerId: g.Peer, Video: g.Video, RequestId: fmt.Sprintf("%x", randomKey()[:16]), RecoverySupported: true}
		r, err = c.rpc(ctx, "Invite", req)
		if err != nil && ctx.Err() == nil {
			r, err = c.rpc(ctx, "Invite", req)
		}
	}
	if err != nil {
		return nil, err
	}
	v := r.GetUpdate().GetCall()
	if v == nil || v.CallId == "" || v.Video != g.Video || v.Phase == call.Phase_ENDED || r.Update.AnsweredElsewhere {
		c.finish()
		return nil, errScope
	}
	if g.Action == pb.DesktopCall_ANSWER {
		if v.CallId != g.CallId || v.CalleeId != g.Owner || v.CallerId != g.Peer || v.Phase != call.Phase_CONNECTING && v.Phase != call.Phase_CONNECTED {
			return nil, errScope
		}
	} else if v.CallerId != g.Owner || v.CalleeId != g.Peer {
		return nil, errScope
	}
	c.granted = true
	c.appAlert = false
	c.current = v
	c.quiet()
	if ctx.Err() != nil || c.d.ctx.Err() != nil {
		c.hangup()
		c.finish()
		return nil, errScope
	}
	c.summary()
	g.CallId = v.CallId
	g.Snapshot = encode(r)
	g.Name = c.name(g.Peer)
	c.refreshCard()
	if b, err := os.ReadFile(filepath.Join(c.d.support, "video_call.json")); err == nil && len(b) < 4096 {
		g.Settings = b
	}
	return g, nil
}

// Only the granted renderer can submit signals and report actual track health.
// It cannot start, accept or address a different call.
func (c *calls) invoke(ctx context.Context, p *connection, q *pb.InvokeRequest) (proto.Message, error) {
	switch q.Route {
	case "local/GroupVoiceMembers", "local/GroupVoiceFriends", "local/GroupVoiceAvatar":
		return c.voiceDetails(ctx, p, q)
	}
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.voice != nil {
		return c.invokeVoice(ctx, p, q)
	}
	if p.peer != c.peer || !c.granted || c.current == nil || q.Request == nil {
		return nil, errScope
	}
	id := c.current.CallId
	req, err := q.Request.UnmarshalNew()
	if err != nil {
		return nil, err
	}
	switch v := req.(type) {
	case *call.SyncRequest:
		if q.Route != "call/Sync" || v.CallId != id || v.Ringing {
			return nil, errScope
		}
		if v.Generation != c.current.Generation {
			v.Connected = false
		}
		v.SessionToken = ""
	case *call.SignalRequest:
		if q.Route != "call/Signal" || v.CallId != id || v.Signal == nil || v.Signal.Generation != c.current.Generation {
			return nil, errScope
		}
		v.SessionToken = ""
	case *call.ActionRequest:
		if q.Route != "call/Hangup" || v.CallId != id {
			return nil, errScope
		}
		v.SessionToken = ""
	default:
		return nil, errScope
	}
	r, err := c.rpc(ctx, q.Route[5:], req)
	if err != nil {
		return nil, err
	}
	if v := r.GetUpdate().GetCall(); v != nil {
		if v.CallId != id {
			return nil, errors.New("call no longer current")
		}
		if v.Phase == call.Phase_ENDED || r.Update.AnsweredElsewhere {
			c.endCard(v, r.Update.AnsweredElsewhere)
			c.finish()
		} else if v.Version >= c.current.Version {
			c.current = v
			c.refreshCard()
		}
	}
	a, err := anypb.New(r)
	return &pb.InvokeResponse{Result: &pb.InvokeResponse_Response{Response: a}}, err
}
