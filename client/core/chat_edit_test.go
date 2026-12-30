package core

import (
	"context"
	"errors"
	"fmt"
	"testing"

	pb "github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

func TestPagedEditPublishesOnlyAcceptedHeaders(t *testing.T) {
	reject := false
	r := receiptRuntime(t, 3, nil, func(q *pb.StoreRequest) error {
		if len(q.Changes) != 1 || q.Metadata != nil {
			t.Fatalf("unexpected changes: %d", len(q.Changes))
		}
		if reject {
			return errors.New("disk full")
		}
		return nil
	})
	before := r.state
	key := conversationKey{peer: 2}
	err := r.chatOperation(t.Context(), key, func(_ context.Context, s *pb.RuntimeState) error {
		c := conversationFor(s, key)
		c.OwnRead.ReadThrough = 3
		if err := r.commit(s); err != nil {
			t.Fatal(err)
		}
		if r.state.Conversations[0] != before.Conversations[0] || r.state.Conversations[1] == before.Conversations[1] || before.Conversations[1].OwnRead.ReadThrough != 0 {
			t.Fatal("unexpected sharing")
		}
		c.OwnRead.ReadThrough = 4
		reject = true
		return r.commit(s)
	})
	if err == nil || r.Snapshot().Conversations[1].OwnRead.ReadThrough != 3 {
		t.Fatal("rejected page mutated published state")
	}
	reject = false
	key = conversationKey{peer: 4}
	if err = r.chatOperation(t.Context(), key, func(_ context.Context, s *pb.RuntimeState) error {
		c := conversationFor(s, key)
		for i := int64(1); i <= 2; i++ {
			mergeDelivered(c, &msg.Entry{MsgId: i, SenderId: 4})
			if e := r.commit(s); e != nil {
				return e
			}
		}
		return nil
	}); err != nil {
		t.Fatal(err)
	}
	if r.pages.positions[key] != 3 || r.state.Conversations[3].Cursor != 2 || len(r.state.Conversations[3].Messages) != 0 {
		t.Fatal("missing new header")
	}
}

func BenchmarkPagedChatEdit(b *testing.B) {
	for _, n := range []int{20, 200, 1000} {
		b.Run(fmt.Sprint(n), func(b *testing.B) {
			s := &pb.RuntimeState{GatewayEndpoint: fixtureEndpoint, DeviceInstanceId: "device", OwnerId: 100, Session: testSession()}
			for j := 0; j < n; j++ {
				s.Conversations = append(s.Conversations, &pb.ConversationState{GroupId: fmt.Sprintf("g%d", j), Cursor: 100, ConfirmedCursor: 100, RevocationSeq: proto.Int64(0), OwnRead: &msg.ReadState{ReadThrough: 100}})
			}
			var wire int
			host := func(q *pb.StoreRequest) (*pb.StoreReply, error) {
				if len(q.Changes) != 1 || len(q.Changes[0].Messages) != 1 || q.Metadata != nil {
					b.Fatal("expected one message")
				}
				wire = proto.Size(q)
				c := q.Changes[0]
				return &pb.StoreReply{Revision: q.BaseRevision + 1, Progress: []*pb.ConversationState{{GroupId: c.GroupId, Cursor: c.Cursor}}}, nil
			}
			r, err := newRuntime(nil, &RuntimeOptions{Initial: s, Paged: &PagedStore{Epoch: 1, Revision: 100, Exchange: host}}, fixtureEndpoint)
			if err != nil {
				b.Fatal(err)
			}
			defer r.Close()
			b.ReportAllocs()
			b.ResetTimer()
			for j := 0; j < b.N; j++ {
				if err := r.chatOperation(context.Background(), conversationKey{group: "g0"}, func(_ context.Context, state *pb.RuntimeState) error {
					c := state.Conversations[0]
					mergeDelivered(c, &msg.Entry{MsgId: c.Cursor + 1, SenderId: 101, Kind: msg.Kind_KIND_TEXT, Content: &msg.MessageContent{Body: &msg.MessageContent_Text{Text: &msg.TextContent{Text: "payload"}}}})
					return r.commit(state)
				}); err != nil {
					b.Fatal(err)
				}
			}
			b.StopTimer()
			b.ReportMetric(float64(wire), "PBbytes/op")
		})
	}
}
