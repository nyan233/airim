package core

import (
	"context"
	"errors"
	"io"
	"testing"

	clientpb "github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

func deniedSend() error {
	return serviceError(&rpcerror.RemoteError{Source: "message", Code: int32(messagepb.ErrorCode_MESSAGE_FORBIDDEN), Message: "sending to this user is not allowed"})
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
