package core

import (
	"context"
	"errors"
	"io"
	"testing"

	clientpb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/client/pb/message"
	"github.com/nyan233/airim/client/pb/rpcerror"
	"google.golang.org/protobuf/proto"
)

func deniedSend() error {
	return serviceError(&rpcerror.RemoteError{Source: "message", Code: int32(messagepb.ErrorCode_MESSAGE_FORBIDDEN), Message: "sending to this user is not allowed"})
}

func TestHostTakesOnlyCommittedEnvelopes(t *testing.T) {
	state := &clientpb.RuntimeState{Session: testSession(), DeviceInstanceId: "fixture"}
	var saved *clientpb.StateChange
	var fail bool
	r, err := newRuntime(nil, &RuntimeOptions{Initial: state, StoreState: func(c *clientpb.StateChange) (bool, error) {
		if fail {
			return false, io.ErrShortWrite
		}
		saved = c
		return true, nil
	}}, "")
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	sealed := &messagepb.MessageContent{Body: &messagepb.MessageContent_Encrypted{Encrypted: &messagepb.EncryptedContent{
		Protocol: "sealed", Envelopes: []*messagepb.DeviceEnvelope{{DeviceId: "phone", Ciphertext: []byte("opaque")}},
	}}}
	entry := &messagepb.Entry{MsgId: 1, Content: sealed, Kind: messagepb.Kind_KIND_ENCRYPTED}
	state.Conversations = []*clientpb.ConversationState{{PeerId: 7, Cursor: 1, Messages: []*messagepb.Entry{entry}}}
	state.PendingSends = []*clientpb.PendingSend{{Content: sealed}}
	fail = true
	if !errors.Is(r.commit(state), io.ErrShortWrite) || len(r.Snapshot().Conversations) != 0 {
		t.Fatal("failed host transaction advanced the snapshot")
	}
	fail = false
	if err := r.commit(state); err != nil {
		t.Fatal(err)
	}
	local := r.Snapshot()
	body := local.Conversations[0].Messages[0].Content.GetEncrypted()
	if body.GetProtocol() != "sealed" || len(body.Envelopes) != 0 ||
		!proto.Equal(saved.State, state) || !proto.Equal(local.PendingSends[0].Content, sealed) || len(sealed.GetEncrypted().Envelopes) != 1 {
		t.Fatal("changed original request, metadata, or host copy")
	}
}

func TestReplayDenialStopsQueueAndPublishesTypedEvent(t *testing.T) {
	ctx := t.Context()
	attempts := 0
	r := testRuntime(t, NewMemoryStore(), func(_ context.Context, in proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			return testSession(), nil
		case "message/Send":
			attempts++
			if attempts == 1 {
				return nil, io.ErrUnexpectedEOF
			}
			return nil, deniedSend()
		case "message/ListConversations":
			return &messagepb.ListResponse{}, nil
		case "message/ListGroupConversations":
			return &messagepb.ListGroupConversationsResponse{}, nil
		default:
			t.Fatalf("unexpected route %s", route)
			return nil, nil
		}
	})
	if err := r.Login(ctx, "a", "b"); err != nil {
		t.Fatal(err)
	}
	if err := r.SendGroup(ctx, "project", "hello"); !errors.Is(err, io.ErrUnexpectedEOF) {
		t.Fatal(err)
	}
	for range 2 {
		if err := r.Sync(ctx); err != nil {
			t.Fatal(err)
		}
	}
	if attempts != 2 || len(r.Snapshot().PendingSends) != 0 {
		t.Fatalf("attempts %d, pending %v", attempts, r.Snapshot().PendingSends)
	}
	failures := 0
	for len(r.Events()) > 0 {
		e := <-r.Events()
		switch e.Kind {
		case clientpb.EventKind_ERROR:
			t.Fatalf("duplicate unscoped error: %v", e)
		case clientpb.EventKind_SEND_FAILED:
			failures++
			if !proto.Equal(e.Error, ErrorStatus(deniedSend())) || e.Send.ClientMsgId == "" || e.Send.GroupId != "project" || e.Send.Content.GetText().Text != "hello" {
				t.Fatalf("missing failure context: %v", e)
			}
		}
	}
	if failures != 1 {
		t.Fatalf("expected one failure, got %d", failures)
	}
}

func TestOneShotNeverReplaysAndHostCanRetainItsOwnState(t *testing.T) {
	var last *clientpb.StateChange
	attempts := 0
	ctx := t.Context()
	host := &RuntimeOptions{OnState: func(change *clientpb.StateChange) error {
		last = change
		return nil
	}}
	invoke := testInvoker(func(_ context.Context, in proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			return testSession(), nil
		case "message/Send":
			attempts++
			if attempts == 1 {
				return nil, deniedSend()
			}
			return nil, io.ErrUnexpectedEOF
		case "message/ListConversations":
			return &messagepb.ListResponse{}, nil
		case "message/ListGroupConversations":
			return &messagepb.ListGroupConversationsResponse{}, nil
		default:
			t.Fatalf("unexpected route %s", route)
			return nil, nil
		}
	})
	r, err := newRuntime(invoke, host, "test")
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	if err := r.Login(ctx, "owner", "pass"); err != nil {
		t.Fatal(err)
	}
	var typed *MessageError
	if err := r.Send(ctx, 8, "test"); !errors.As(err, &typed) || typed.Code != messagepb.ErrorCode_MESSAGE_FORBIDDEN {
		t.Fatalf("lost typed error: %v", err)
	}
	if last.Event.Kind != clientpb.EventKind_SEND_FAILED || len(last.State.PendingSends) != 0 {
		t.Fatalf("unexpected host change: %v", last)
	}
	initial := last.State
	p := last.Event.Send
	if err := r.Close(); err != nil {
		t.Fatal(err)
	}
	resumed, err := newRuntime(invoke, &RuntimeOptions{Initial: initial}, "test")
	if err != nil {
		t.Fatal(err)
	}
	defer resumed.Close()
	initial.Session = nil
	if err := resumed.Sync(ctx); err != nil || attempts != 1 {
		t.Fatalf("replay or state alias: %v", err)
	}
	if _, err := resumed.SendOnce(ctx, &messagepb.SendRequest{PeerId: p.PeerId, ClientMsgId: p.ClientMsgId, Kind: p.Kind, Content: p.Content}); !errors.Is(err, io.ErrUnexpectedEOF) {
		t.Fatal(err)
	}
	if err := resumed.Sync(ctx); err != nil || attempts != 2 || len(resumed.Snapshot().PendingSends) != 0 {
		t.Fatal("one-shot request was queued")
	}
}

func TestHostRejectsFailurePreservesServiceError(t *testing.T) {
	ctx := t.Context()
	rejected := errors.New("local history unavailable")
	host := &RuntimeOptions{OnState: func(change *clientpb.StateChange) error {
		if change.Event.Kind == clientpb.EventKind_SEND_FAILED {
			return rejected
		}
		return nil
	}}
	r, err := newRuntime(testInvoker(func(_ context.Context, _ proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			return testSession(), nil
		case "message/Send":
			return nil, deniedSend()
		}
		t.Fatalf("unexpected route %s", route)
		return nil, nil
	}), host, "test")
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	if err := r.Login(ctx, "owner", "pass"); err != nil {
		t.Fatal(err)
	}
	err = r.Send(ctx, 8, "test")
	var typed *MessageError
	if !errors.Is(err, rejected) || !errors.As(err, &typed) || !proto.Equal(ErrorStatus(err), ErrorStatus(deniedSend())) {
		t.Fatalf("missing host or service error: %v", err)
	}
	if len(r.Snapshot().PendingSends) != 0 {
		t.Fatal("rejected request left in replay queue")
	}
}
