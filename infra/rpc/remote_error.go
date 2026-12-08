package rpc

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
)

// RemoteError retains the source service and numeric PB error code across hops.
type RemoteError struct {
	Source  string
	Code    int32
	Message string
}

func (e *RemoteError) Error() string { return fmt.Sprintf("%s: %d: %s", e.Source, e.Code, e.Message) }

// PublicError keeps typed downstream errors intact and logs internal causes
// without exposing database or transport details in the response.
func PublicError(ctx context.Context, source string, err error) *RemoteError {
	var remote *RemoteError
	if errors.As(err, &remote) {
		return remote
	}
	slog.ErrorContext(ctx, "business RPC failed", "error", err)
	return &RemoteError{Source: source, Code: -1, Message: "internal service error"}
}

// DiscoveryError means the target RPC was never attempted.
type DiscoveryError struct {
	Service string
	Cause   error
}

func (e *DiscoveryError) Error() string { return fmt.Sprintf("discover %s: %v", e.Service, e.Cause) }
func (e *DiscoveryError) Unwrap() error { return e.Cause }
