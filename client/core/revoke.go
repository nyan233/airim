package core

import (
	"context"
	"errors"
	clientpb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

// RevokeMessage replaces the cached message with the server's durable placeholder.
// The server enforces authorship and its five-minute recall window. Retrying the
// same request is safe, including after an uncertain network or local save result.
func (r *Runtime) RevokeMessage(ctx context.Context, request *messagepb.MessageRequest) (*messagepb.Entry, error) {
	key := conversationKey{peer: request.GetPeerId(), group: request.GetGroupId()}
	if !key.valid() || request.GetMsgId() <= 0 {
		return nil, errors.New("revocation requires a destination and message ID")
	}
	var entry *messagepb.Entry
	err := r.chatOperation(ctx, key, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil {
			return err
		}
		if given := request.GetSessionToken(); given != "" && given != token {
			return ErrNoSession
		}
		req := proto.Clone(request).(*messagepb.MessageRequest)
		req.SessionToken = token
		response, err := invoke[*messagepb.MessageResponse](ctx, r, "message/Revoke", req)
		if err != nil {
			return err
		}
		entry = response.GetMessage()
		if entry.GetMsgId() != req.MsgId || entry.GetRevokedAtMs() <= 0 || entry.GetContent() != nil {
			return errors.New("message/Revoke returned an invalid placeholder")
		}
		mergeEntries(conversationFor(state, key), entry)
		if err := r.commit(state); err != nil {
			return err
		}
		r.emitForSession(token, &clientpb.RuntimeEvent{Kind: clientpb.EventKind_MESSAGE_REVOKED,
			PeerId: key.peer, GroupId: key.group, MessageId: entry.MsgId, Message: proto.Clone(entry).(*messagepb.Entry)})
		return nil
	})
	return entry, err
}
