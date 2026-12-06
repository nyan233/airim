package rpc

import (
	"context"
	"crypto/rand"
	"encoding/binary"
	"fmt"
	"strconv"

	"github.com/nyan233/airim/infra/logging"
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
// inherited headers. It does not modify ctx. The same values are attached as
// logging request fields, so logs written with the returned context carry the
// caller identity and call IDs automatically.
func WithHeaders(ctx context.Context, headers Headers) context.Context {
	ctx = context.WithValue(ctx, headersKey{}, headers)
	return logging.WithRequest(ctx, requestInfo(headers))
}

// HeadersFromContext returns the received or explicitly supplied headers.
// A context without headers returns the zero value.
func HeadersFromContext(ctx context.Context) Headers {
	headers, _ := ctx.Value(headersKey{}).(Headers)
	return headers
}

// localService is the service name of the running process, configured once by
// Main. Outgoing calls use it as from_service so that downstream services can
// apply caller-based policies and logs attribute the immediate caller.
var localService string

func writeHeaders(ctx context.Context, wire *lrpcctx.Context) {
	headers := HeadersFromContext(ctx)
	if localService != "" {
		headers.FromService = localService
	}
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
	headers := Headers{
		FromService: wire.Header.Load(HeaderFromService),
		CallFromID:  parent,
		CallID:      id,
		ReqID:       wire.Header.Load(HeaderReqID),
	}
	wire.SetValue(headersKey{}, headers)
	logging.WithRequest(wire, requestInfo(headers))
	return nil
}

func requestInfo(headers Headers) logging.RequestInfo {
	return logging.RequestInfo{
		FromService: headers.FromService,
		CallFromID:  headers.CallFromID,
		CallID:      headers.CallID,
		ReqID:       headers.ReqID,
	}
}
