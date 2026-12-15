package rpc

import (
	"context"
	"errors"
	"fmt"
	"log/slog"

	"github.com/nyan233/airim/infra/rpc/rpcerror"
)

type RemoteError = rpcerror.RemoteError

// PublicError keeps typed downstream errors intact and logs internal causes
// without exposing database or transport details in the response.
func PublicError(ctx context.Context, source string, err error) *RemoteError {
	var remote *RemoteError
	if errors.As(err, &remote) {
		return remote
	}
	slog.ErrorContext(ctx, "business RPC failed", "error", err)
	return &RemoteError{Source: source, Code: rpcerror.SystemError, Message: "internal service error"}
}

// DiscoveryError means the target RPC was never attempted.
type DiscoveryError struct {
	Service string
	Cause   error
}

func (e *DiscoveryError) Error() string { return fmt.Sprintf("discover %s: %v", e.Service, e.Cause) }
func (e *DiscoveryError) Unwrap() error { return e.Cause }
