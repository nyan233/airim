package core

import (
	"errors"

	clientpb "github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func sameSend(a, b *clientpb.PendingSend) bool {
	return a.ClientMsgId == b.ClientMsgId && a.PeerId == b.PeerId && a.GroupId == b.GroupId
}

// Transport errors and an expired session do not establish a delivery outcome.
func definitiveFailure(err error) bool {
	var remote *rpcerror.RemoteError
	if !errors.As(err, &remote) {
		return false
	}
	switch remote.Source {
	case "gateway":
		return remote.Code != int32(gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED)
	case "user":
		return remote.Code != int32(userpb.ErrorCode_USER_UNAUTHENTICATED)
	default:
		return true
	}
}

func (r *Runtime) reportSendFailure(state *clientpb.RuntimeState, p *clientpb.PendingSend, cause error) error {
	event := &clientpb.RuntimeEvent{Kind: clientpb.EventKind_SEND_FAILED, PeerId: p.PeerId, GroupId: p.GroupId,
		Send: proto.CloneOf(p), Error: ErrorStatus(cause)}
	if err := r.commitEvent(state, event); err != nil {
		// Never retry a definitively rejected request on reconnect, even
		// when a host cannot accept the optional failure details.
		return errors.Join(cause, err, r.commit(state))
	}
	return cause
}
