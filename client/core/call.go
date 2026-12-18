package core

import (
	"context"
	"errors"
	"strings"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protoreflect"
)

// CallEvents is independent of chat catch-up and the persistent state queue.
// Bindings drain it first. The host requests call/Sync on call.resync.
func (r *Runtime) CallEvents() <-chan *clientpb.RuntimeEvent { return r.calls }

func (r *Runtime) routeCall(token string, n *mqtt.Notification) bool {
	if !strings.HasPrefix(n.EventType, "call.") {
		return false
	}
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.ctx.Err() != nil || token == "" || r.state.GetSession().GetSessionToken() != token || n.SchemaVersion != 1 {
		return true
	}
	event := &clientpb.RuntimeEvent{Kind: clientpb.EventKind_NOTIFICATION, Notification: n, EventId: n.EventId}
	select {
	case r.calls <- event:
	default:
		// A snapshot replaces the lost suffix, including SDP and the ICE cursor.
		for len(r.calls) > 0 {
			select {
			case <-r.calls:
			default:
			}
		}
		r.calls <- &clientpb.RuntimeEvent{Kind: clientpb.EventKind_NOTIFICATION, Notification: &mqtt.Notification{EventType: "call.resync", SchemaVersion: 1}}
	}
	return true
}

// Call control does not mutate RuntimeState. Avoid r.op, which may be held
// by a slow chat sync, but check the session again before returning the reply.
func (r *Runtime) invokeCall(ctx context.Context, request proto.Message, route string) (proto.Message, error) {
	method, ok := publicRoutes[route]
	if !ok || request == nil || !request.ProtoReflect().IsValid() || request.ProtoReflect().Descriptor() != method.Input() {
		return nil, errors.New("invalid call operation")
	}
	r.mu.Lock()
	token, err := sessionToken(r.state)
	r.mu.Unlock()
	if err != nil {
		return nil, err
	}
	request = proto.Clone(request)
	p := request.ProtoReflect()
	field := p.Descriptor().Fields().ByName("session_token")
	if supplied := p.Get(field).String(); supplied != "" && supplied != token {
		return nil, ErrNoSession
	}
	p.Set(field, protoreflect.ValueOfString(token))
	ctx, cancel := context.WithTimeout(ctx, 5*time.Second)
	defer cancel()
	stop := context.AfterFunc(r.ctx, cancel)
	defer stop()
	response, err := r.gateway.Invoke(ctx, request, route)
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.ctx.Err() != nil || r.state.GetSession().GetSessionToken() != token {
		return nil, ErrNoSession
	}
	return response, err
}
