package rpc

import (
	"context"
	"crypto/rand"
	"encoding/binary"
	"fmt"
	"strconv"

	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
)

const (
	HeaderFromService = "from_service"
	HeaderCallID      = "call_id"
	HeaderCallFromID  = "call_from_id"
	HeaderReqID       = "req_id"
)

// Headers carries caller and tracing metadata independently of the RPC payload.
// A receiving server assigns a fresh CallID and sets CallFromID to the
// incoming CallID. Pass the received context to link a downstream call.
type Headers struct {
	FromService string
	CallFromID  uint64
	CallID      uint64
	ReqID       string
}

type headersKey struct{}

// WithHeaders returns a context with the supplied headers, replacing any
// inherited headers. It does not modify ctx.
func WithHeaders(ctx context.Context, headers Headers) context.Context {
	return context.WithValue(ctx, headersKey{}, headers)
}

// HeadersFromContext returns the received or explicitly supplied headers.
// A context without headers returns the zero value.
func HeadersFromContext(ctx context.Context) Headers {
	headers, _ := ctx.Value(headersKey{}).(Headers)
	return headers
}

func writeHeaders(ctx context.Context, wire *lrpcctx.Context) {
	headers := HeadersFromContext(ctx)
	if headers.FromService != "" {
		wire.Header.Store(HeaderFromService, headers.FromService)
	}
	wire.Header.Store(HeaderCallFromID, strconv.FormatUint(headers.CallFromID, 10))
	wire.Header.Store(HeaderCallID, strconv.FormatUint(headers.CallID, 10))
	if headers.ReqID != "" {
		wire.Header.Store(HeaderReqID, headers.ReqID)
	}
}

func readHeaders(wire *lrpcctx.Context) error {
	var parent uint64
	if raw := wire.Header.Load(HeaderCallID); raw != "" {
		var err error
		parent, err = strconv.ParseUint(raw, 10, 64)
		if err != nil {
			return fmt.Errorf("invalid %s: %w", HeaderCallID, err)
		}
	}
	var id uint64
	for id == 0 || id == parent {
		var data [8]byte
		if _, err := rand.Read(data[:]); err != nil {
			return fmt.Errorf("generate call_id: %w", err)
		}
		id = binary.LittleEndian.Uint64(data[:])
	}
	wire.Header.Store(HeaderCallFromID, strconv.FormatUint(parent, 10))
	wire.Header.Store(HeaderCallID, strconv.FormatUint(id, 10))
	wire.SetValue(headersKey{}, Headers{
		FromService: wire.Header.Load(HeaderFromService),
		CallFromID:  parent,
		CallID:      id,
		ReqID:       wire.Header.Load(HeaderReqID),
	})
	return nil
}
