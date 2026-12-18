package core

import (
	"context"
	"errors"
	"testing"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	call "github.com/nyan233/airim/service/call/client/pb"
	user "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

type callTransport struct{}

func (callTransport) Invoke(_ context.Context, in proto.Message, route string) (proto.Message, error) {
	if in.(*call.SyncRequest).SessionToken != "session" || route != "call/Sync" {
		return nil, ErrNoSession
	}
	return &call.CallResponse{}, nil
}

func TestCallIndependentOfChatSync(t *testing.T) {
	r, err := newRuntime(callTransport{}, &RuntimeOptions{Initial: &clientpb.RuntimeState{DeviceInstanceId: "test", Session: &user.AuthResponse{SessionToken: "session", ExpiresAt: time.Now().Unix() + 500}}}, "")
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	r.op.Lock()
	defer r.op.Unlock()
	req := &call.SyncRequest{}
	if _, err = r.Invoke(t.Context(), req, "call/Sync"); err != nil || req.SessionToken != "" {
		t.Fatal(err)
	}
	req.SessionToken = "old"
	if _, err = r.Invoke(t.Context(), req, "call/Sync"); !errors.Is(err, ErrNoSession) {
		t.Fatal(err)
	}
	hint := &mqtt.Notification{EventType: "call.signal", SchemaVersion: 1}
	r.routeCall("old", hint)
	if len(r.calls) != 0 {
		t.Fatal("old session event")
	}
	for range cap(r.calls) + 1 {
		r.routeCall("session", hint)
	}
	if n := (<-r.CallEvents()).Notification.EventType; n != "call.resync" {
		t.Fatal(n)
	}
	if r.routeCall("session", &mqtt.Notification{EventType: "message.new"}) {
		t.Fatal("chat diverted")
	}
}
