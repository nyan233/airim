package client

import (
	"context"
	"fmt"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protoreflect"
)

// Call supports CLI/platform dispatch while preserving the same discovery,
// codec and typed error handling as the generated convenience methods.
func (c *Client) Call(ctx context.Context, method string, request, response proto.Message) error {
	descriptor := pb.File_infra_mq_api_proto.Services().ByName("mq").Methods().ByName(protoreflect.Name(method))
	if descriptor == nil || request == nil || response == nil || request.ProtoReflect().Descriptor().FullName() != descriptor.Input().FullName() || response.ProtoReflect().Descriptor().FullName() != descriptor.Output().FullName() {
		return fmt.Errorf("invalid MQ method or request/response types")
	}
	return rpc.CallWithCodec(ctx, c.addr, "mq", method, request, response, c.codec)
}

// CaptureHeaders saves the publisher's context alongside its transactional
// outbox record. RestoreMessageContext is used by the background outbox sender.
func CaptureHeaders(ctx context.Context) []*pb.HeaderKeyValue {
	var result []*pb.HeaderKeyValue
	for _, header := range rpc.SnapshotHeaders(ctx) {
		if header.Key != "airim-deadline" {
			result = append(result, &pb.HeaderKeyValue{Key: header.Key, Value: header.Value})
		}
	}
	return result
}
func RestoreMessageContext(ctx context.Context, msg *pb.Message) (context.Context, error) {
	if msg == nil {
		return nil, fmt.Errorf("message required")
	}
	values := make([]rpc.HeaderValue, 0, len(msg.Headers))
	for _, header := range msg.Headers {
		if header == nil {
			return nil, fmt.Errorf("nil header")
		}
		values = append(values, rpc.HeaderValue{Key: header.Key, Value: header.Value})
	}
	return rpc.RestoreHeaders(ctx, values)
}
