package core

import (
	"context"
	"errors"
	"slices"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

// Native file stores keep terminal failures in a per-account SQLite table.
// Other stores (including the browser) keep the same records in their snapshot.
type failureStore interface {
	loadFailed(gateway string, owner int64) ([]*clientpb.FailedSend, error)
	putFailed(gateway string, owner int64, f *clientpb.FailedSend) error
	removeFailed(gateway string, owner int64, p *clientpb.PendingSend) error
}

func sameSend(a, b *clientpb.PendingSend) bool {
	return a.ClientMsgId == b.ClientMsgId && a.PeerId == b.PeerId && a.GroupId == b.GroupId
}

func failedSend(state *clientpb.RuntimeState, p *clientpb.PendingSend) *clientpb.FailedSend {
	for _, f := range state.FailedSends {
		if sameSend(f.Send, p) {
			return f
		}
	}
	return nil
}

func sendForbidden(err error) bool {
	var remote *rpcerror.RemoteError
	return errors.As(err, &remote) && remote.Source == "message" && remote.Code == int32(messagepb.ErrorCode_MESSAGE_FORBIDDEN)
}

func (r *Runtime) restoreFailed(state *clientpb.RuntimeState) error {
	store, ok := r.store.(failureStore)
	if !ok || state.OwnerId == 0 {
		return nil
	}
	failed, err := store.loadFailed(state.GatewayEndpoint, state.OwnerId)
	if err != nil {
		return err
	}
	state.FailedSends = failed
	if len(failed) == 0 {
		return nil
	}

	// A crash between the two writes can leave a stale pending entry, or
	// a confirmed message whose SQLite record has not been retired yet.
	state.PendingSends = slices.DeleteFunc(state.PendingSends, func(p *clientpb.PendingSend) bool {
		return failedSend(state, p) != nil
	})
	for _, c := range state.Conversations {
		if err := r.confirmFailed(state, c, c.Messages); err != nil {
			return err
		}
	}
	return nil
}

func (r *Runtime) recordFailure(ctx context.Context, state *clientpb.RuntimeState, p *clientpb.PendingSend, cause error) error {
	f := failedSend(state, p)
	if f == nil {
		f = &clientpb.FailedSend{Send: p, CreatedAtMs: time.Now().UnixMilli()}
		state.FailedSends = append(state.FailedSends, f)
	}
	f.Error = ErrorStatus(cause)
	f.BlockedByMe = false
	// MESSAGE_FORBIDDEN also covers non-contacts and group permissions.
	// Only our own privacy setting can justify a specific blacklist hint.
	if p.PeerId > 0 && sendForbidden(cause) {
		lookup, cancel := context.WithTimeout(ctx, 2*time.Second)
		defer cancel()
		prefs, _ := invoke[*userpb.PreferencesResponse](lookup, r, "user/GetConversationPreferences",
			&userpb.GetConversationPreferencesRequest{SessionToken: state.Session.SessionToken, PeerId: p.PeerId})
		f.BlockedByMe = prefs.GetPreferences().GetBlocked()
	}
	if store, ok := r.store.(failureStore); ok {
		if err := store.putFailed(state.GatewayEndpoint, state.OwnerId, f); err != nil {
			return err
		}
	}
	return nil
}

// A manual retry can reach the server even if its response is lost. Both
// Send and Sync retire the local bubble, scoped to this sender and chat.
func (r *Runtime) confirmFailed(state *clientpb.RuntimeState, c *clientpb.ConversationState, entries []*messagepb.Entry) error {
	if len(state.FailedSends) == 0 {
		return nil
	}
	for _, e := range entries {
		if e.SenderId != state.OwnerId || e.MsgId <= 0 || e.ClientMsgId == "" {
			continue
		}
		p := &clientpb.PendingSend{PeerId: c.PeerId, GroupId: c.GroupId, ClientMsgId: e.ClientMsgId}
		if f := failedSend(state, p); f != nil {
			if store, ok := r.store.(failureStore); ok {
				if err := store.removeFailed(state.GatewayEndpoint, state.OwnerId, f.Send); err != nil {
					return err
				}
			}
			state.FailedSends = slices.DeleteFunc(state.FailedSends, func(v *clientpb.FailedSend) bool { return v == f })
		}
	}
	return nil
}

func (r *Runtime) marshalState(state *clientpb.RuntimeState) ([]byte, error) {
	if _, ok := r.store.(failureStore); ok {
		failed := state.FailedSends
		state.FailedSends = nil
		defer func() { state.FailedSends = failed }()
	}
	return proto.Marshal(state)
}
