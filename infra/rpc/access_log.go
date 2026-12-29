package rpc

import (
	"errors"
	"fmt"
	"log/slog"
	"os"
	"reflect"
	"strconv"
	"strings"
	"sync/atomic"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/logging"
	"github.com/nyan233/airim/infra/rpc/rawhttp"
	jjs "github.com/nyan233/jjs-go"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"github.com/nyan233/littlerpc/core/middle/plugin"
	rpcerror "github.com/nyan233/littlerpc/core/protocol/error"
	"google.golang.org/protobuf/encoding/protojson"
	"google.golang.org/protobuf/proto"
)

const (
	requestPayloadBytesEnv  = "AIRIM_RPC_LOG_REQ_MAX_BYTES"
	responsePayloadBytesEnv = "AIRIM_RPC_LOG_RSP_MAX_BYTES"
	defaultPayloadBytes     = 4096
)

// RPCLogConfig limits request and response snapshots in RPC access logs. The
// limits count bytes of the serialized JSON snapshot before the record is
// written. Zero disables the corresponding snapshot; negative values are
// rejected.
type RPCLogConfig struct {
	RequestMaxBytes  int
	ResponseMaxBytes int
}

var rpcLogConfig atomic.Pointer[RPCLogConfig]

func init() {
	rpcLogConfig.Store(&RPCLogConfig{
		RequestMaxBytes:  defaultPayloadBytes,
		ResponseMaxBytes: defaultPayloadBytes,
	})
}

// ConfigureRPCLogging updates the snapshot limits for subsequent calls.
// In-flight calls keep the limits captured when they started.
func ConfigureRPCLogging(config RPCLogConfig) error {
	if config.RequestMaxBytes < 0 || config.ResponseMaxBytes < 0 {
		return fmt.Errorf("RPC payload log limits must be nonnegative")
	}
	rpcLogConfig.Store(&config)
	return nil
}

func loadRPCLogConfig() error {
	config := *rpcLogConfig.Load()
	for name, target := range map[string]*int{
		requestPayloadBytesEnv:  &config.RequestMaxBytes,
		responsePayloadBytesEnv: &config.ResponseMaxBytes,
	} {
		raw, ok := os.LookupEnv(name)
		if !ok {
			continue
		}
		value, err := strconv.Atoi(raw)
		if err != nil {
			return fmt.Errorf("invalid %s: %w", name, err)
		}
		*target = value
	}
	return ConfigureRPCLogging(config)
}

// accessLog writes one structured record per RPC call with optional truncated
// request and response snapshots.
type accessLog struct {
	plugin.AbstractServer
}

type rpcCallState struct {
	callCtx     *lrpcctx.Context
	method      string
	started     time.Time
	request     []slog.Attr
	omitPayload string
}

type rpcCallStateKey struct{}

func (a *accessLog) Call4S(pctx *lrpcctx.Context, args []reflect.Value, incoming rpcerror.LErrorDesc) rpcerror.LErrorDesc {
	if incoming != nil || pctx == nil || pctx.ServiceName == metricsRPC || pctx.ServiceName == nodeService+".Identity" || len(args) == 0 {
		return nil
	}
	callCtx, ok := args[0].Interface().(*lrpcctx.Context)
	if !ok {
		return nil
	}
	if serverStreamContext(args) != nil {
		pctx = callCtx
		args = args[1:] // Skip the injected sender when recording the request.
	}
	logger := slog.Default()
	if !logger.Enabled(callCtx, slog.LevelInfo) && !logger.Enabled(callCtx, slog.LevelError) {
		return nil
	}
	state := &rpcCallState{
		callCtx:     callCtx,
		method:      pctx.ServiceName,
		started:     time.Now(),
		omitPayload: payloadOmission(pctx.ServiceName, args[1:]),
	}
	if config := *rpcLogConfig.Load(); state.omitPayload == "" && config.RequestMaxBytes > 0 && len(args) > 1 {
		state.request = payloadAttrs("req", args[1:], config.RequestMaxBytes)
	}
	pctx.SetValue(rpcCallStateKey{}, state)
	return nil
}

func (a *accessLog) AfterCall4S(ctx *lrpcctx.Context, args, results []reflect.Value, callErr rpcerror.LErrorDesc) rpcerror.LErrorDesc {
	if call := serverStreamContext(args); call != nil {
		ctx = call
	}
	if ctx == nil {
		return nil
	}
	state, _ := ctx.Value(rpcCallStateKey{}).(*rpcCallState)
	ctx.SetValue(rpcCallStateKey{}, nil)
	if state == nil {
		return nil
	}

	elapsed := time.Since(state.started)
	attrs := make([]slog.Attr, 0, len(state.request)+9)
	attrs = append(attrs, state.request...)
	attrs = append(attrs,
		slog.String("module", "rpc"),
		slog.String("rpc_method", state.method),
		slog.String("start_time", state.started.UTC().Format(time.RFC3339Nano)),
		slog.Float64("duration_ms", float64(elapsed)/float64(time.Millisecond)),
	)
	if remote := state.callCtx.RemoteAddr; remote != nil {
		attrs = append(attrs, slog.String("remote_addr", remote.String()))
	}

	if state.omitPayload != "" {
		attrs = append(attrs, slog.String("payload_omitted", state.omitPayload))
	}
	if config := *rpcLogConfig.Load(); state.omitPayload == "" && config.ResponseMaxBytes > 0 {
		response := results
		if n := len(response); n > 0 && isErrorValue(response[n-1]) {
			response = response[:n-1]
		}
		if len(response) > 0 {
			attrs = append(attrs, payloadAttrs("rsp", response, config.ResponseMaxBytes)...)
		}
	}

	failure := callFailure(results, callErr)
	status := "ok"
	level := slog.LevelInfo
	if failure != nil {
		status = "error"
		level = slog.LevelError
		var remote *RemoteError
		if errors.As(failure, &remote) {
			attrs = append(attrs, slog.String("error_source", remote.Source), slog.Int("error_code", int(remote.Code)))
		} else {
			attrs = append(attrs, slog.String("error", failure.Error()))
		}
	}
	attrs = append(attrs, slog.String("status", status))
	slog.Default().LogAttrs(state.callCtx, level, "rpc", attrs...)
	return nil
}

func payloadOmission(method string, args []reflect.Value) string {
	// Signaling contains network addresses, SDP and short-lived TURN credentials.
	if strings.HasPrefix(method, "call.") {
		return "call_signaling"
	}
	for _, arg := range args {
		if arg.IsValid() && arg.CanInterface() {
			if _, ok := arg.Interface().(*rawhttp.RawReq); ok {
				return "raw_http"
			}
		}
	}
	// A grant can be nested inside a JSON string or a protobuf bytes field.
	// Do not depend on field-name redaction for these request/response pairs.
	if strings.HasPrefix(method, "storage.") {
		return "file_credentials"
	}
	switch method {
	case "user.RegisterPushEndpoint", "user.UnregisterPushEndpoint", "user.BatchPushTargets", "user.ResolvePushEndpoint", "user.InvalidatePushEndpoint", "syspush.HandlePush", "mq.Publish", "mq.PublishBatch", "message.HandlePrivatePush", "message.HandleGroupPush", "mqtt.BatchPublish":
		return "private_delivery"
	case "admin.ListRequestTraces", "admin.QueryRequestTrace", "admin.QueryLogs", "admin.QueryRequestLogs":
		return "observability"
	case "admin.ManageStorage", "user.ApplyAvatarUpload", "media.PreUpload",
		"media.InspectFile", "media.Get", "media.CompleteUpload":
		return "file_credentials"
	case "metakv.Get", "metakv.Put", "metakv.Watch", "metakv.WatchStream":
		for _, arg := range args {
			if arg.IsValid() && arg.CanInterface() {
				if req, ok := arg.Interface().(interface{ GetKey() string }); ok && req.GetKey() == "config/storage/object_storage" {
					return "file_credentials"
				}
			}
		}
	}
	if method == "admin.ExecuteSQL" {
		return "sql"
	}
	if omitSensitivePayload(method, args) {
		return "invitation_credentials"
	}
	return ""
}

// Invitation codes, signing keys and callback URLs may also occur in unnamed
// metakv values. Keep correlation and timing without payloads.
func omitSensitivePayload(method string, args []reflect.Value) bool {
	if strings.HasPrefix(method, "bot.") || method == "admin.CreateMerchant" || method == "media.UploadAsBot" {
		return true
	}
	switch method {
	case "metakv.Get", "metakv.Put", "metakv.Watch", "metakv.WatchStream":
		for _, arg := range args {
			if arg.IsValid() && arg.CanInterface() {
				if req, ok := arg.Interface().(interface{ GetKey() string }); ok && strings.HasPrefix(req.GetKey(), "bot/private/") {
					return true
				}
			}
		}
	case "admin.GenerateInvitationCodes", "admin.ListInvitationCodes", "admin.DisableInvitationCode",
		"user.AdminGenerateInvitationCodes", "user.AdminListInvitationCodes", "user.AdminDisableInvitationCode":
		return true
	}
	return false
}

func callFailure(results []reflect.Value, callErr rpcerror.LErrorDesc) error {
	if callErr != nil {
		return callErr
	}
	if len(results) == 0 {
		return nil
	}
	if last := results[len(results)-1]; isErrorValue(last) {
		if err, _ := last.Interface().(error); err != nil {
			return err
		}
	}
	if !results[0].IsValid() {
		return nil
	}
	// Generated handlers can return nil error with a business status in the response.
	response := results[0].Interface()
	if value, ok := response.(interface{ RPCError() error }); ok {
		msg, isProto := response.(proto.Message)
		if !isProto || msg.ProtoReflect().IsValid() {
			return value.RPCError()
		}
	} else if msg, ok := response.(proto.Message); ok {
		// Database still uses a legacy failure envelope.
		value := msg.ProtoReflect()
		if field := value.Descriptor().Fields().ByName("failure"); field != nil && value.Has(field) {
			return errors.New("database operation failed")
		}
	}
	return nil
}

var errorType = reflect.TypeOf((*error)(nil)).Elem()

func isErrorValue(value reflect.Value) bool {
	return value.IsValid() && value.Type().Implements(errorType)
}

// payloadAttrs serializes one or more values, redacts credential-looking keys
// and truncates the JSON snapshot to limit bytes.
func payloadAttrs(prefix string, values []reflect.Value, limit int) []slog.Attr {
	data := make([]byte, 0, 256)
	switch len(values) {
	case 0:
		return nil
	case 1:
		snapshot, ok := marshalPayload(values[0].Interface())
		if !ok {
			return nil
		}
		data = append(data, redactPayload(snapshot)...)
	default:
		data = append(data, '[')
		for i, value := range values {
			if i > 0 {
				data = append(data, ',')
			}
			snapshot, ok := marshalPayload(value.Interface())
			if !ok {
				return nil
			}
			data = append(data, redactPayload(snapshot)...)
		}
		data = append(data, ']')
	}
	original := len(data)
	if original > limit {
		data = truncateUTF8(data, limit)
	}
	attrs := []slog.Attr{
		slog.String(prefix, string(data)),
		slog.Int(prefix+"_bytes", original),
	}
	if original > limit {
		attrs = append(attrs, slog.Bool(prefix+"_truncated", true))
	}
	return attrs
}

func marshalPayload(value any) ([]byte, bool) {
	if value == nil {
		return []byte("null"), true
	}
	if message, ok := value.(proto.Message); ok {
		if !message.ProtoReflect().IsValid() {
			return []byte("null"), true
		}
		data, err := protojson.MarshalOptions{UseProtoNames: true}.Marshal(message)
		if err != nil {
			return []byte(fmt.Sprintf("<%T: %v>", value, err)), true
		}
		return data, true
	}
	data, err := jjs.Marshal(value)
	if err != nil {
		return []byte(fmt.Sprintf("<%T: %v>", value, err)), true
	}
	return data, true
}

func redactPayload(data []byte) []byte {
	var value any
	if err := jjs.Unmarshal(data, &value); err != nil {
		return data
	}
	redacted, err := jjs.Marshal(redactValue(value))
	if err != nil {
		return data
	}
	return redacted
}

func redactValue(value any) any {
	switch v := value.(type) {
	case map[string]any:
		for key, child := range v {
			if logging.IsSensitiveKey(key) {
				v[key] = "[REDACTED]"
				continue
			}
			v[key] = redactValue(child)
		}
		return v
	case []any:
		for i, child := range v {
			v[i] = redactValue(child)
		}
		return v
	default:
		return value
	}
}

const truncationMarker = "...(truncated)"

func truncateUTF8(data []byte, limit int) []byte {
	if len(data) <= limit {
		return data
	}
	available := limit - len(truncationMarker)
	if available <= 0 {
		return []byte(truncationMarker[:limit])
	}
	cut := available
	for cut > 0 && !utf8.RuneStart(data[cut]) {
		cut--
	}
	result := make([]byte, 0, cut+len(truncationMarker))
	result = append(result, data[:cut]...)
	return append(result, truncationMarker...)
}
