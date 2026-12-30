package binding

import (
	"testing"

	"github.com/nyan233/airim/client/core"
	pb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/client/pb/message"
	userpb "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
	"google.golang.org/protobuf/types/known/emptypb"
)

func snapshotFixture(t testing.TB, n int) (*Client, []byte) {
	t.Helper()
	const endpoint = "http://127.0.0.1:1"
	chat := &pb.ConversationState{PeerId: 7}
	for i := 1; i <= n; i++ {
		chat.Messages = append(chat.Messages, &messagepb.Entry{
			MsgId: int64(i), SenderId: 7, Kind: messagepb.Kind_KIND_TEXT,
			Content: &messagepb.MessageContent{Body: &messagepb.MessageContent_Text{Text: &messagepb.TextContent{Text: "a conversation with a local history"}}},
		})
	}
	// An expired synthetic session keeps the realtime worker offline.
	initial := &pb.RuntimeState{GatewayEndpoint: endpoint, DeviceInstanceId: "test", OwnerId: 9, Session: &userpb.AuthResponse{SessionToken: "fixture"}, Conversations: []*pb.ConversationState{chat}}
	c, err := Open(endpoint, &core.RuntimeOptions{Initial: initial})
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { c.Close() })
	input, err := anypb.New(&emptypb.Empty{})
	if err != nil {
		t.Fatal(err)
	}
	req, err := proto.Marshal(&pb.InvokeRequest{Route: "runtime/Snapshot", Request: input})
	if err != nil {
		t.Fatal(err)
	}
	return c, req
}

func TestSnapshotCallMatchesPublicState(t *testing.T) {
	c, req := snapshotFixture(t, 8)
	res, err := c.Call(req)
	if err != nil {
		t.Fatal(err)
	}
	var rsp pb.InvokeResponse
	if err = proto.Unmarshal(res, &rsp); err != nil {
		t.Fatal(err)
	}
	state := new(pb.RuntimeState)
	if err = rsp.GetResponse().UnmarshalTo(state); err != nil {
		t.Fatal(err)
	}
	if !proto.Equal(state, c.runtime.Snapshot()) {
		t.Fatal("different binding snapshot")
	}
	wrong, _ := anypb.New(new(pb.RuntimeCredentials))
	invalid, _ := proto.Marshal(&pb.InvokeRequest{Route: "runtime/Snapshot", Request: wrong})
	res, err = c.Call(invalid)
	if err != nil {
		t.Fatal(err)
	}
	if err = proto.Unmarshal(res, &rsp); err != nil || rsp.GetError() == nil {
		t.Fatal("bad payload did not produce a service error")
	}
}

func BenchmarkSnapshotCall(b *testing.B) {
	c, req := snapshotFixture(b, 10000)
	b.ReportAllocs()
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		if _, err := c.Call(req); err != nil {
			b.Fatal(err)
		}
	}
}
