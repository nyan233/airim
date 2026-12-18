package message

import (
	"context"
	"regexp"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

var callID = regexp.MustCompile("^[0-9a-f]{32}$")

// Only the call service can append a server-generated summary. A colon keeps
// these idempotency keys outside the namespace accepted by Send.
func (s *Server) RecordCall(ctx context.Context, req *pb.RecordCallRequest) (*pb.MessageResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "call" {
		return nil, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "internal method")
	}
	c := req.GetCall()
	if req.GetCallerId() <= 0 || req.CalleeId <= 0 || req.CallerId == req.CalleeId || !callID.MatchString(c.GetCallId()) || c.DurationMs < 0 {
		return nil, invalidContent("invalid call record")
	}
	switch c.Result {
	case "CANCELLED", "DECLINED", "MISSED", "FAILED", "COMPLETED", "BUSY":
	default:
		return nil, invalidContent("invalid call outcome")
	}
	entry := &pb.SendRequest{
		PeerId: req.CalleeId, ClientMsgId: "call:" + c.CallId, Kind: pb.Kind_KIND_CALL,
		Content: &pb.MessageContent{Body: &pb.MessageContent_Call{Call: c}},
	}
	data, err := proto.Marshal(entry.Content)
	if err != nil {
		return nil, err
	}
	return s.storeMessage(ctx, conversationTarget{owner: req.CallerId, peer: req.CalleeId}, entry, nil, data)
}
