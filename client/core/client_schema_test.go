package core

import (
	"encoding/json"
	"strings"
	"testing"

	messagepb "github.com/nyan233/airim/client/pb/message"
	timelinepb "github.com/nyan233/airim/client/pb/timeline"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protoreflect"
	"google.golang.org/protobuf/reflect/protoregistry"
	"google.golang.org/protobuf/types/known/anypb"
)

func TestClientSchema(t *testing.T) {
	protoregistry.GlobalFiles.RangeFiles(func(file protoreflect.FileDescriptor) bool {
		if !strings.HasPrefix(string(file.Package()), "airim.") {
			return true
		}
		if file.Services().Len() != 0 || file.Extensions().Len() != 0 || strings.HasSuffix(file.Path(), "/model.proto") {
			t.Errorf("unexpected server definitions in %s", file.Path())
		}
		return true
	})
	for route, method := range publicRoutes {
		for _, desc := range []protoreflect.MessageDescriptor{method.input, method.output.Descriptor()} {
			name := desc.FullName()
			msg, err := anypb.UnmarshalNew(&anypb.Any{TypeUrl: "type.googleapis.com/" + string(name)}, proto.UnmarshalOptions{})
			if err != nil || msg.ProtoReflect().Descriptor() != desc {
				t.Fatalf("%s: failed to resolve %s via Any: %v", route, name, err)
			}
		}
		if reply := method.output.New().Interface().(gatewayReply); reply.GetStatus().RPCError() != nil {
			t.Errorf("%s: empty response must have a successful status", route)
		}
	}
}

func TestGatewayContentJSON(t *testing.T) {
	for _, tc := range []struct {
		content proto.Message
		wire    string
	}{
		{&messagepb.MessageContent{}, `{"text":{"text":"hello"}}`},
		{&timelinepb.PostContent{}, `{"image_text":{"text":"hello"}}`},
	} {
		if err := json.Unmarshal([]byte(tc.wire), tc.content); err != nil {
			t.Fatal(err)
		}
		data, err := json.Marshal(tc.content)
		if err != nil || string(data) != tc.wire {
			t.Fatalf("gateway JSON for %T: %s, %v", tc.content, data, err)
		}
		if err := json.Unmarshal([]byte(`{"text":{},"image_text":{},"link":{}}`), tc.content); err == nil {
			t.Fatalf("%T accepted multiple oneof variants", tc.content)
		}
	}
}
