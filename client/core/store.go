package core

import (
	"fmt"

	clientpb "github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

// RuntimeOptions lets a host resume and observe a protocol session. All
// fields are optional. A nil options pointer means an in-memory session.
type RuntimeOptions struct {
	// ObjectOrigin pins the HTTPS S3 origin for custom gateway domains.
	// im.example.com defaults to https://objects.example.com.
	ObjectOrigin string
	// ProxyAddress is applied before starting realtime or restoring a session.
	// This local preference is never written into the account snapshot.
	ProxyAddress string
	// Set at most one resolver for direct connections. Both empty keeps
	// system DNS. Neither setting is persisted in RuntimeState.
	TencentHTTPDNSToken string
	DoHURL              string // HTTPS endpoint accepting RFC 8484 POST requests
	// Initial is copied. Its gateway must match the current connection.
	Initial *clientpb.RuntimeState
	// OnState observes ordered changes before publication or confirmation
	// to the server. Return an error to reject a transition. The callback
	// owns its copy and must not re-enter operations on this runtime.
	OnState func(*clientpb.StateChange) error
	// StoreState replaces OnState for hosts that keep received envelopes
	// separately. Return true only after taking durable ownership of them.
	StoreState func(*clientpb.StateChange) (tookEnvelopes bool, err error)
	// Paged supplies an independent local message store instead of OnState.
	Paged *PagedStore
}

func (r *Runtime) accept(state *clientpb.RuntimeState, event *clientpb.RuntimeEvent) (bool, error) {
	if r.onState == nil {
		return false, nil
	}
	taken, err := r.onState(proto.CloneOf(&clientpb.StateChange{State: state, Event: event}))
	if err != nil {
		return false, fmt.Errorf("host rejected client state: %w", err)
	}
	return taken, nil
}
