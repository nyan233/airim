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

func TestReplayDenialStopsQueueAndOnlyNotifiesState(t *testing.T) {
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
	state := r.Snapshot()
	if attempts != 2 || len(state.FailedSends) != 1 || len(state.PendingSends) != 0 || state.FailedSends[0].BlockedByMe ||
		state.FailedSends[0].Send.ClientMsgId == "" || state.FailedSends[0].Send.GroupId != "project" {
		t.Fatalf("unexpected send state after replay: %v", state)
	}
	for len(r.Events()) > 0 {
		if e := <-r.Events(); e.Kind == clientpb.EventKind_ERROR {
			t.Fatalf("unexpected global error: %v", e)
		}
	}
}

func TestFailedSendConfirmationRequiresOwnerAndConversation(t *testing.T) {
	r := testRuntime(t, NewMemoryStore(), nil)
	f := &clientpb.FailedSend{Send: &clientpb.PendingSend{PeerId: 3, ClientMsgId: "id"}}
	state := &clientpb.RuntimeState{OwnerId: 1, FailedSends: []*clientpb.FailedSend{f}}
	for _, tc := range []struct {
		peer, sender int64
		left         int
	}{{3, 3, 1}, {4, 1, 1}, {3, 1, 0}} {
		chat := &clientpb.ConversationState{PeerId: tc.peer}
		e := &messagepb.Entry{MsgId: 1, ClientMsgId: "id", SenderId: tc.sender}
		if err := r.confirmFailed(state, chat, []*messagepb.Entry{e}); err != nil || len(state.FailedSends) != tc.left {
			t.Fatalf("confirmation %+v, %v, %v", tc, state, err)
		}
	}
}
