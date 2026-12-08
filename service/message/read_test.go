package message

import (
	"testing"

	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestMergeReadPreservesGapsUntilAnotherDeviceFillsThem(t *testing.T) {
	old := &pb.ReadState{ReadThrough: 99}
	jump := []*pb.ReadRange{{First: 105, Last: 110}, {First: 101, Last: 106}}
	read := mergeRead(old, jump, 0)
	want := &pb.ReadState{ReadThrough: 99, Extra: []*pb.ReadRange{{First: 101, Last: 110}}}
	if !proto.Equal(read, want) {
		t.Fatalf("jump read: got %v, want %v", read, want)
	}
	merged := mergeRead(read, []*pb.ReadRange{{First: 100, Last: 100}}, 0)
	if !proto.Equal(merged, &pb.ReadState{ReadThrough: 110}) {
		t.Fatalf("gap filled: got %v, want read through 110", merged)
	}
	if !proto.Equal(read, want) {
		t.Fatalf("merge mutated previous snapshot: %v", read)
	}
}
