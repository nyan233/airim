package rpc

import (
	"context"
	"crypto/rand"
	"encoding/binary"
	"fmt"
	"sort"
	"strconv"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/logging"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"github.com/nyan233/littlerpc/core/protocol/message"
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
type headerValuesKey struct{}

// HeaderValue is a transport-neutral entry in a persistent header snapshot.
type HeaderValue struct {
	Key   string
	Value string
}

// SnapshotHeaders copies non-identity headers, including unknown keys. The
// returned slice is independent of littlerpc's non-thread-safe Context.
func SnapshotHeaders(ctx context.Context) []HeaderValue {
	var values []HeaderValue
	if wire, ok := ctx.(*lrpcctx.Context); ok {
		wire.Header.Range(func(key, value string) bool {
			if identityHeaderKey(key) {
				return true
			}
			values = append(values, HeaderValue{Key: key, Value: value})
			return true
		})
	} else if stored, ok := ctx.Value(headerValuesKey{}).([]HeaderValue); ok {
		values = append(values, stored...)
	}
	sort.Slice(values, func(i, j int) bool { return values[i].Key < values[j].Key })
	return values
}

// RestoreHeaders restores a snapshot on a new task's lifecycle. An old RPC
// deadline belongs to the previous call and is deliberately not restored.
func RestoreHeaders(ctx context.Context, values []HeaderValue) (context.Context, error) {
	if len(values) > 128 {
		return nil, fmt.Errorf("too many RPC headers")
	}
	seen := make(map[string]bool, len(values))
	copyValues := make([]HeaderValue, 0, len(values))
	var headers Headers
	total := 0
	for _, value := range values {
		total += len(value.Key) + len(value.Value)
		if value.Key == "" || seen[value.Key] || !utf8.ValidString(value.Key) || !utf8.ValidString(value.Value) || total > 32<<10 {
			return nil, fmt.Errorf("invalid, duplicate or oversized RPC headers")
		}
		seen[value.Key] = true
		if value.Key == deadlineHeader || identityHeaderKey(value.Key) {
			continue
		}
		copyValues = append(copyValues, value)
		switch value.Key {
		case HeaderFromService:
			headers.FromService = value.Value
		case HeaderReqID:
			headers.ReqID = value.Value
		case HeaderCallID, HeaderCallFromID:
			id, err := strconv.ParseUint(value.Value, 10, 64)
			if err != nil {
				return nil, fmt.Errorf("invalid %s: %w", value.Key, err)
			}
			if value.Key == HeaderCallID {
				headers.CallID = id
			} else {
				headers.CallFromID = id
			}
		}
	}
	ctx = context.WithValue(ctx, identityKey{}, nil)
	ctx = context.WithValue(ctx, headerValuesKey{}, copyValues)
	ctx = context.WithValue(ctx, headersKey{}, headers)
	return logging.WithRequest(ctx, requestInfo(headers)), nil
}

// WithHeaders returns a context with the supplied headers, replacing any
// inherited headers. It does not modify ctx. The same values are attached as
// logging request fields, so logs written with the returned context carry the
// caller identity and call IDs automatically.
func WithHeaders(ctx context.Context, headers Headers) context.Context {
	values := SnapshotHeaders(ctx)
	known := map[string]string{
		HeaderFromService: headers.FromService, HeaderReqID: headers.ReqID,
		HeaderCallID: strconv.FormatUint(headers.CallID, 10), HeaderCallFromID: strconv.FormatUint(headers.CallFromID, 10),
	}
	result := make([]HeaderValue, 0, len(values)+4)
	for _, value := range values {
		if _, exists := known[value.Key]; !exists {
			result = append(result, value)
		}
	}
	for key, value := range known {
		if value != "" {
			result = append(result, HeaderValue{Key: key, Value: value})
		}
	}
	ctx = context.WithValue(ctx, headerValuesKey{}, result)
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
	for _, value := range SnapshotHeaders(ctx) {
		if !callControlHeader(value.Key) && !identityHeaderKey(value.Key) {
			wire.Header.Store(value.Key, value.Value)
		}
	}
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

// These belong to one wire call. In particular, copying an old codec header
// would override littlerpc's selected encoder after the payload was encoded.
func callControlHeader(key string) bool {
	switch key {
	case deadlineHeader, message.ContextId, message.CodecScheme, message.PackerScheme, message.ErrorCode, message.ErrorMessage, message.ErrorMore:
		return true
	default:
		return false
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
	id, err := nextCallID(parent)
	if err != nil {
		return err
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
	wire.SetValue(headerValuesKey{}, SnapshotHeaders(wire))
	logging.WithRequest(wire, requestInfo(headers))
	return nil
}

// StartRootCall starts a trace at an entry point outside the RPC transport.
func StartRootCall(ctx context.Context, service, requestID string) (context.Context, error) {
	id, err := nextCallID(0)
	if err != nil {
		return nil, err
	}
	ctx = context.WithValue(ctx, identityKey{}, nil)
	return WithHeaders(ctx, Headers{FromService: service, ReqID: requestID, CallID: id}), nil
}

func nextCallID(parent uint64) (uint64, error) {
	for {
		var data [8]byte
		if _, err := rand.Read(data[:]); err != nil {
			return 0, fmt.Errorf("generate call_id: %w", err)
		}
		id := binary.LittleEndian.Uint64(data[:])
		if id != 0 && id != parent {
			return id, nil
		}
	}
}

func requestInfo(headers Headers) logging.RequestInfo {
	return logging.RequestInfo{
		FromService: headers.FromService,
		CallFromID:  headers.CallFromID,
		CallID:      headers.CallID,
		ReqID:       headers.ReqID,
	}
}
