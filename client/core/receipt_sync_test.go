package core

import (
	"context"
	"errors"
	pb "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	mqtt "github.com/nyan233/airim/client/pb/mqtt"
	user "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
	"testing"
	"time"
)

const fixtureEndpoint = "https://im.example.test"

func receiptRuntime(t *testing.T, count int, invoke testInvoker, store func(*pb.StoreRequest) error) *Runtime {
	t.Helper()
	initial := &pb.RuntimeState{DeviceInstanceId: "d", GatewayEndpoint: fixtureEndpoint, OwnerId: 100, Session: testSession()}
	for i := range count {
		initial.Conversations = append(initial.Conversations, &pb.ConversationState{PeerId: int64(i + 1), Cursor: 10, ConfirmedCursor: 10, OwnRead: &msg.ReadState{}, RevocationSeq: proto.Int64(0)})
	}
	r, err := newRuntime(invoke, &RuntimeOptions{Initial: initial, Paged: &PagedStore{Epoch: 1, Revision: 5, Exchange: func(q *pb.StoreRequest) (*pb.StoreReply, error) {
		if q.Operation != pb.StoreOperation_STORE_COMMIT {
			return nil, errors.New("unexpected query")
		}
		if store != nil {
			if e := store(q); e != nil {
				return &pb.StoreReply{Rejected: true}, nil
			}
		}
		res := &pb.StoreReply{Revision: q.BaseRevision + 1}
		for _, c := range q.Changes {
			res.Progress = append(res.Progress, &pb.ConversationState{PeerId: c.PeerId, GroupId: c.GroupId, JoinedRevision: c.JoinedRevision, Cursor: c.Cursor, PendingStreamIds: c.PendingStreamIds})
		}
		return res, nil
	}}}, fixtureEndpoint)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { r.Close() })
	return r
}

func TestReceiptEventsRepairAndMarkReply(t *testing.T) {
	var reads []int64
	writes := 0
	share := true
	own := int64(0)
	api := func(_ context.Context, req proto.Message, route string) (proto.Message, error) {
		switch route {
		case "message/ListConversations":
			return &msg.ListResponse{Conversations: []*msg.Conversation{
				{PeerId: 1, LatestMsgId: 10, LatestRevocationSeq: proto.Int64(0), OwnRead: &msg.ReadState{}},
				{PeerId: 2, LatestMsgId: 10, LatestRevocationSeq: proto.Int64(0), OwnRead: &msg.ReadState{}},
			}}, nil
		case "message/ListGroupConversations":
			return &msg.ListGroupConversationsResponse{}, nil
		case "message/GetReadState":
			peer := req.(*msg.ConversationRequest).PeerId
			reads = append(reads, peer)
			res := &msg.ReadResponse{Own: &msg.ReadState{}}
			if peer == 2 {
				res.Own.ReadThrough = own
				if share {
					res.Peer = &msg.ReadState{ReadThrough: 3}
				}
			}
			return res, nil
		case "message/MarkRead":
			return &msg.ReadResponse{Own: &msg.ReadState{ReadThrough: 5, Extra: []*msg.ReadRange{{First: 8, Last: 9}}}}, nil
		case "user/SetChatDefaults":
			return &user.ChatDefaultsResponse{}, nil
		}
		return nil, errors.New(route)
	}
	r := receiptRuntime(t, 2, api, func(q *pb.StoreRequest) error { writes++; return nil })
	ctx := t.Context()
	check := func(want int) {
		t.Helper()
		if err := r.Sync(ctx); err != nil || len(reads) != want {
			t.Fatalf("sync reads=%v, err=%v", reads, err)
		}
	}
	check(2)
	check(2)
	payload, _ := proto.Marshal(&msg.NotificationHint{PeerId: 2})
	push := func(kind string) {
		t.Helper()
		_, err := r.handleDecoded(ctx, "session", &mqtt.Notification{SchemaVersion: 1, EventType: kind, Payload: payload})
		if err != nil || reads[len(reads)-1] != 2 {
			t.Fatalf("receipt event %v %v", reads, err)
		}
	}
	own = 4
	push("message.read")
	if r.Snapshot().Conversations[1].OwnRead.ReadThrough != 4 {
		t.Fatal("other device read did not converge")
	}
	share = false
	push("message.peer_read")
	if r.Snapshot().Conversations[1].PeerRead != nil {
		t.Fatal("stale peer receipt")
	}
	prior := writes
	push("message.peer_read")
	if writes != prior {
		t.Fatal("duplicate event triggered a write")
	}
	out, err := r.Invoke(ctx, &msg.MarkReadRequest{PeerId: 2, ReadThrough: 5}, "message/MarkRead")
	if err != nil {
		t.Fatal(err)
	}
	out.(*msg.ReadResponse).Own.ReadThrough = 99
	check(5)
	c := r.Snapshot().Conversations[1]
	if c.OwnRead.ReadThrough != 5 || len(c.OwnRead.Extra) != 1 {
		t.Fatalf("lost read result %v", c)
	}
	own = 6
	if err = r.syncWithReads(ctx, "session", true); err != nil || len(reads) != 7 || r.Snapshot().Conversations[1].OwnRead.ReadThrough != 6 {
		t.Fatalf("reconnect: %v %v", reads, err)
	}
	r.readCheck = time.Now().Add(-receiptRepairEvery)
	check(9)
	check(9)
	_, err = r.Invoke(ctx, &user.SetChatDefaultsRequest{ShareReadReceipts: proto.Bool(false)}, "user/SetChatDefaults")
	if err != nil {
		t.Fatal(err)
	}
	check(11)
	_, err = r.Invoke(ctx, &msg.MarkReadRequest{SessionToken: "expired", PeerId: 2}, "message/MarkRead")
	if !errors.Is(err, ErrNoSession) {
		t.Fatal("accepted a stale mark")
	}
}
