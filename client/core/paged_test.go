package core

import (
	"context"
	"errors"
	"testing"

	pb "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

func TestHistoryEchoPublishesQueueWithoutAdvancingSync(t *testing.T) {
	const gateway = "https://im.example.test"
	initial := &pb.RuntimeState{DeviceInstanceId: "device", GatewayEndpoint: gateway, OwnerId: 100, Session: testSession(),
		Conversations: []*pb.ConversationState{{PeerId: 2, Cursor: 42, ConfirmedCursor: 40}},
		PendingSends:  []*pb.PendingSend{{PeerId: 2, ClientMsgId: "local"}}}
	var calls int
	r, err := newRuntime(nil, &RuntimeOptions{Initial: initial, Paged: &PagedStore{Epoch: 1, Revision: 4, Exchange: func(q *pb.StoreRequest) (*pb.StoreReply, error) {
		calls++
		if !q.History || q.BeforeId != 102 || len(q.Completed) != 1 || len(q.Changes) != 1 || q.Changes[0].Cursor != 42 {
			t.Fatal("wrong historical delta")
		}
		return &pb.StoreReply{Revision: 5, Progress: []*pb.ConversationState{{PeerId: 2, Cursor: 42, ConfirmedCursor: 40}}}, nil
	}}}, gateway)
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	req := &msg.HistoryRequest{PeerId: 2, BeforeMsgId: 102}
	if err = r.saveHistory(initial, req, &msg.PageResponse{Messages: []*msg.Entry{{MsgId: 1}, {MsgId: 2}}}); err == nil {
		t.Fatal("invalid order accepted")
	}
	if err = r.saveHistory(initial, req, &msg.PageResponse{Messages: []*msg.Entry{{MsgId: 101, SenderId: 100, ClientMsgId: "local"}}}); err != nil {
		t.Fatal(err)
	}
	next := r.Snapshot()
	chat := next.Conversations[0]
	if calls != 1 || len(next.PendingSends) != 0 || chat.Cursor != 42 || chat.ConfirmedCursor != 40 || len(chat.Messages) != 0 {
		t.Fatal("queue, progress or retained history diverged")
	}
}

func TestPagedCommitsAreBoundedAndRetriedBeforePublication(t *testing.T) {
	const gateway = "https://im.example.test"
	initial := &pb.RuntimeState{DeviceInstanceId: "device", GatewayEndpoint: gateway, OwnerId: 100, Session: testSession(),
		Conversations: []*pb.ConversationState{{PeerId: 2, Cursor: 100}, {PeerId: 3, Cursor: 90}}}
	var first *pb.StoreRequest
	var attempts int
	r, err := newRuntime(nil, &RuntimeOptions{Initial: initial, Paged: &PagedStore{Epoch: 9, Revision: 3, Exchange: func(q *pb.StoreRequest) (*pb.StoreReply, error) {
		attempts++
		if q.Operation != pb.StoreOperation_STORE_COMMIT || q.Epoch != 9 || len(q.Changes) != 1 || q.Metadata != nil {
			t.Fatalf("unexpected delta shape")
		}
		if attempts == 1 {
			first = proto.CloneOf(q)
			return nil, errors.New("lost ack")
		}
		if attempts == 2 {
			if !proto.Equal(q, first) || len(q.Changes[0].Messages) != 1 || q.BaseRevision != 3 {
				t.Fatal("resubmission changed")
			}
			return &pb.StoreReply{Revision: 4, Progress: []*pb.ConversationState{{PeerId: 2, Cursor: 103}}}, nil
		}
		if q.BaseRevision != 4 || len(q.Changes[0].Messages) != 0 {
			t.Fatal("unrelated messages retained")
		}
		return &pb.StoreReply{Rejected: true}, nil
	}}}, gateway)
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	err = r.operation(context.Background(), func(_ context.Context, state *pb.RuntimeState) error {
		c := state.Conversations[0]
		mergeDelivered(c, &msg.Entry{MsgId: 101})
		return r.commit(state)
	})
	if err != nil {
		t.Fatal(err)
	}
	c := r.Snapshot().Conversations[0]
	if c.Cursor != 103 || len(c.Messages) != 0 || len(c.Blocks) != 0 {
		t.Fatal("message retained or cursor lost")
	}
	err = r.operation(context.Background(), func(_ context.Context, state *pb.RuntimeState) error {
		state.Conversations[0].ConfirmedCursor = 103
		return r.commit(state)
	})
	if err == nil || r.Snapshot().Conversations[0].ConfirmedCursor != 0 {
		t.Fatal("rejected commit was published")
	}
}

func TestPagedRejectsHistoryInBootstrap(t *testing.T) {
	const gateway = "https://im.example.test"
	state := &pb.RuntimeState{GatewayEndpoint: gateway, Conversations: []*pb.ConversationState{{PeerId: 2, Messages: []*msg.Entry{{MsgId: 1}}}}}
	_, err := newRuntime(nil, &RuntimeOptions{Initial: state, Paged: &PagedStore{Epoch: 1, Exchange: func(*pb.StoreRequest) (*pb.StoreReply, error) { panic("unexpected") }}}, gateway)
	if err == nil {
		t.Fatal("accepted a full snapshot")
	}
}
