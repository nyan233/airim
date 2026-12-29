package message

import (
	"testing"

	"github.com/nyan233/airim/service/message/client/pb"
	json "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

func TestRevocationZeroCursorJSON(t *testing.T) {
	// A zero head advertises incremental sync; an absent head is a legacy server.
	list := &pb.ListResponse{Conversations: []*pb.Conversation{
		{PeerId: 2, LatestRevocationSeq: proto.Int64(0)}, {PeerId: 3},
	}}
	data, err := json.Marshal(list)
	if err != nil {
		t.Fatal(err)
	}
	var decoded pb.ListResponse
	if err := json.Unmarshal(data, &decoded); err != nil || !proto.Equal(list, &decoded) {
		t.Fatalf("lost zero head: %s %v", data, err)
	}
	var req pb.CheckStatusRequest
	if err := json.Unmarshal([]byte(`{"peer_id":2,"after_revocation_seq":0}`), &req); err != nil || req.AfterRevocationSeq == nil {
		t.Fatalf("lost zero cursor: %v %v", &req, err)
	}
}
