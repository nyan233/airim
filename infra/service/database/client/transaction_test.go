package client

import (
	"context"
	"errors"
	"testing"

	"github.com/nyan233/airim/infra/service/database/client/pb"
)

func TestRetryConflict(t *testing.T) {
	conflict := &OperationError{Code: pb.Failure_TRANSACTION_CONFLICT}
	unknown := errors.New("commit result unknown")
	calls := 0
	err := retryConflict(t.Context(), func() error {
		calls++
		if calls == 1 {
			return conflict
		}
		return unknown
	})
	if calls != 2 || !errors.Is(err, unknown) {
		t.Fatalf("calls=%d err=%v", calls, err)
	}
	ctx, cancel := context.WithCancel(t.Context())
	err = retryConflict(ctx, func() error { cancel(); return conflict })
	if !errors.Is(err, context.Canceled) {
		t.Fatalf("backoff ignored cancellation: %v", err)
	}
}
