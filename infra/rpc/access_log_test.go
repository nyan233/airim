package rpc

import (
	"bufio"
	"bytes"
	"encoding/json"
	"errors"
	"log/slog"
	"reflect"
	"strings"
	"testing"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/logging"
	"github.com/nyan233/airim/infra/rpc/rawhttp"
	"github.com/nyan233/airim/infra/rpc/rpcerror"

	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/types/known/emptypb"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

type loggingRPC struct{}

func TestObservabilityAccessLogMetadata(t *testing.T) {
	for _, method := range []string{"admin.ListRequestTraces", "admin.QueryRequestTrace", "admin.QueryLogs", "admin.QueryRequestLogs"} {
		t.Run(method, func(t *testing.T) {
			buf := captureLogs(t)
			ctx := lrpcctx.NewContext(t.Context())
			ctx.ServiceName = method
			logger := &accessLog{}
			logger.Call4S(ctx, []reflect.Value{reflect.ValueOf(ctx), reflect.ValueOf(wrapperspb.String("private-search"))}, nil)
			status := &rpcerror.Status{Source: "permission", Code: 10006, Message: "private-response"}
			logger.AfterCall4S(ctx, nil, []reflect.Value{reflect.ValueOf(status), reflect.Zero(errorType)}, nil)
			record := findRPCRecord(t, buf.Bytes(), method)
			if record["payload_omitted"] != "observability" || strings.Contains(buf.String(), "private-") {
				t.Fatal("query payload or raw business message logged")
			}
			if record["error_source"] != "permission" || record["error_code"] != float64(10006) || record["status"] != "error" {
				t.Fatalf("incorrect business status: %v", record)
			}
			if _, err := time.Parse(time.RFC3339Nano, record["start_time"].(string)); err != nil {
				t.Fatal(err)
			}
		})
	}
}

func (*loggingRPC) Empty(_ *lrpcctx.Context, _ *emptypb.Empty) (*emptypb.Empty, error) {
	return &emptypb.Empty{}, nil
}

func (*loggingRPC) Echo(_ *lrpcctx.Context, req *wrapperspb.StringValue) (*wrapperspb.StringValue, error) {
	if req.GetValue() == "fail" {
		return nil, errors.New("boom")
	}
	return req, nil
}

func captureLogs(t *testing.T) *bytes.Buffer {
	t.Helper()
	var buf bytes.Buffer
	previous := slog.Default()
	slog.SetDefault(logging.New(&buf, slog.LevelDebug))
	t.Cleanup(func() { slog.SetDefault(previous) })
	return &buf
}

func decodeLogRecords(t *testing.T, data []byte) []map[string]any {
	t.Helper()
	var records []map[string]any
	scanner := bufio.NewScanner(bytes.NewReader(data))
	scanner.Buffer(make([]byte, 0, 64*1024), 4*1024*1024)
	for scanner.Scan() {
		line := scanner.Bytes()
		if len(line) == 0 {
			continue
		}
		var record map[string]any
		if err := json.Unmarshal(line, &record); err != nil {
			t.Fatalf("log line %q is not JSON: %v", line, err)
		}
		records = append(records, record)
	}
	if err := scanner.Err(); err != nil {
		t.Fatal(err)
	}
	return records
}

func findRPCRecord(t *testing.T, data []byte, method string) map[string]any {
	t.Helper()
	for _, record := range decodeLogRecords(t, data) {
		if record["rpc_method"] == method && record["msg"] == "rpc" {
			return record
		}
	}
	t.Fatalf("no access log record for %s in:\n%s", method, data)
	return nil
}

func TestRPCAccessLogRecordsRequestAndResponse(t *testing.T) {
	buf := captureLogs(t)
	ctx, addr := startLoopback(t, &loggingRPC{})
	ctx = WithHeaders(ctx, Headers{FromService: "gateway", ReqID: "req-log"})

	reply := new(wrapperspb.StringValue)
	if err := Call(ctx, addr, "loopback", "Echo", wrapperspb.String("hello"), reply); err != nil {
		t.Fatal(err)
	}

	record := findRPCRecord(t, buf.Bytes(), "loopback.Echo")
	if record["status"] != "ok" || record["module"] != "rpc" {
		t.Fatalf("unexpected status/module: %#v", record)
	}
	if record["from_service"] != "gateway" || record["req_id"] != "req-log" {
		t.Fatalf("missing request headers in log: %#v", record)
	}
	if _, ok := record["call_id"].(string); !ok {
		t.Fatalf("call_id is not a decimal string: %#v", record["call_id"])
	}
	if _, ok := record["duration_ms"].(float64); !ok {
		t.Fatalf("duration_ms is not a number: %#v", record["duration_ms"])
	}
	// wrapperspb.StringValue is a well-known protobuf type, so protojson
	// encodes it as a JSON string instead of an object.
	request, _ := record["req"].(string)
	if request != `"hello"` {
		t.Fatalf("request snapshot = %q", request)
	}
	response, _ := record["rsp"].(string)
	if response != `"hello"` {
		t.Fatalf("response snapshot = %q", response)
	}
	if strings.Contains(request, "[REDACTED]") {
		t.Fatalf("non-sensitive request was redacted: %q", request)
	}
}

func TestRPCAccessLogLimitsPayloadSize(t *testing.T) {
	buf := captureLogs(t)
	if err := ConfigureRPCLogging(RPCLogConfig{RequestMaxBytes: 8, ResponseMaxBytes: 8}); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		if err := ConfigureRPCLogging(RPCLogConfig{
			RequestMaxBytes:  defaultPayloadBytes,
			ResponseMaxBytes: defaultPayloadBytes,
		}); err != nil {
			t.Errorf("restore RPC log config: %v", err)
		}
	})

	ctx, addr := startLoopback(t, &loggingRPC{})
	reply := new(wrapperspb.StringValue)
	if err := Call(ctx, addr, "loopback", "Echo", wrapperspb.String("a lengthy request body"), reply); err != nil {
		t.Fatal(err)
	}

	record := findRPCRecord(t, buf.Bytes(), "loopback.Echo")
	request, _ := record["req"].(string)
	if len(request) != 8 {
		t.Fatalf("request snapshot length = %d, want 8: %q", len(request), request)
	}
	if record["req_truncated"] != true {
		t.Fatalf("req_truncated = %#v", record["req_truncated"])
	}
	originalBytes, ok := record["req_bytes"].(float64)
	if !ok || originalBytes <= 8 {
		t.Fatalf("req_bytes = %#v", record["req_bytes"])
	}
	response, _ := record["rsp"].(string)
	if len(response) > 8 {
		t.Fatalf("response snapshot length = %d, want <= 8", len(response))
	}
}

func TestRPCAccessLogRecordsErrors(t *testing.T) {
	buf := captureLogs(t)
	ctx, addr := startLoopback(t, &loggingRPC{})
	reply := new(wrapperspb.StringValue)
	if err := Call(ctx, addr, "loopback", "Echo", wrapperspb.String("fail"), reply); err == nil {
		t.Fatal("expected the RPC to fail")
	}

	record := findRPCRecord(t, buf.Bytes(), "loopback.Echo")
	if record["status"] != "error" || record["level"] != "error" {
		t.Fatalf("unexpected status/level: %#v", record)
	}
	if record["error"] != "boom" {
		t.Fatalf("error field = %#v", record["error"])
	}
}

func TestRedactPayloadMasksCredentialKeys(t *testing.T) {
	data := []byte(`{"session_id":"opaque-credential","apply_token":"secret","device_key":"device-secret","signature":"signed-proof","proof":"qr-credential","nested":{"password":"hunter2","safe":"ok"},"list":[{"operator_token":"x"}]}`)
	redacted := string(redactPayload(data))
	for _, want := range []string{`"session_id":"[REDACTED]"`, `"apply_token":"[REDACTED]"`, `"device_key":"[REDACTED]"`, `"signature":"[REDACTED]"`, `"proof":"[REDACTED]"`, `"password":"[REDACTED]"`, `"operator_token":"[REDACTED]"`, `"safe":"ok"`} {
		if !strings.Contains(redacted, want) {
			t.Fatalf("redacted payload %q does not contain %q", redacted, want)
		}
	}
	for _, secret := range []string{"secret", "device-secret", "signed-proof", "qr-credential", "hunter2", `"x"`} {
		if strings.Contains(redacted, secret) {
			t.Fatalf("redacted payload %q still contains %q", redacted, secret)
		}
	}
}

func TestRPCAccessLogProtectsInvitations(t *testing.T) {
	const code = "0123456789abcdef"
	for _, method := range []string{
		"admin.GenerateInvitationCodes", "admin.ListInvitationCodes", "admin.DisableInvitationCode",
		"user.AdminGenerateInvitationCodes", "user.AdminListInvitationCodes", "user.AdminDisableInvitationCode",
	} {
		t.Run(method, func(t *testing.T) {
			buf := captureLogs(t)
			ctx := lrpcctx.NewContext(t.Context())
			ctx.ServiceName = method
			logging.WithRequest(ctx, logging.RequestInfo{ReqID: "invitation-log-test"})
			req := map[string]any{"code": code}
			logger := &accessLog{}
			logger.Call4S(ctx, []reflect.Value{reflect.ValueOf(ctx), reflect.ValueOf(req)}, nil)
			logger.AfterCall4S(ctx, nil, []reflect.Value{reflect.ValueOf(map[string]any{"code": code})}, nil)
			record := findRPCRecord(t, buf.Bytes(), method)
			if strings.Contains(buf.String(), code) || record["req"] != nil || record["rsp"] != nil {
				t.Fatalf("invitation payload leaked: %s", buf)
			}
			if record["req_id"] != "invitation-log-test" || record["status"] != "ok" || record["duration_ms"] == nil || record["payload_omitted"] != "invitation_credentials" {
				t.Fatalf("missing invitation call metadata: %#v", record)
			}
		})
	}
	redacted := string(redactPayload([]byte(`{"invitation_code":"0123456789abcdef","invitationCode":"0123456789abcdef","status":{"code":10006}}`)))
	if strings.Contains(redacted, code) || !strings.Contains(redacted, `"code":10006`) {
		t.Fatalf("invitation credential or business code redaction incorrect: %s", redacted)
	}
}

func TestRPCAccessLogOmitsSQL(t *testing.T) {
	const method = "admin.ExecuteSQL"
	buf := captureLogs(t)
	ctx := lrpcctx.NewContext(t.Context())
	ctx.ServiceName = method
	logger := &accessLog{}
	req := wrapperspb.String("SELECT 'private-value'")
	logger.Call4S(ctx, []reflect.Value{reflect.ValueOf(ctx), reflect.ValueOf(req)}, nil)
	logger.AfterCall4S(ctx, nil, []reflect.Value{reflect.ValueOf(wrapperspb.String("private-value"))}, nil)
	record := findRPCRecord(t, buf.Bytes(), method)
	if record["payload_omitted"] != "sql" || record["req"] != nil || record["rsp"] != nil || strings.Contains(buf.String(), "private-value") {
		t.Fatal("expected only SQL call metadata")
	}
}

func TestTruncateUTF8KeepsValidBoundaries(t *testing.T) {
	input := []byte("日志-infrastructure")
	for _, limit := range []int{1, 4, 8, 12, len(input)} {
		got := truncateUTF8(input, limit)
		if !utf8.Valid(got) {
			t.Fatalf("truncateUTF8(%d) produced invalid UTF-8: %q", limit, got)
		}
		if limit >= len(truncationMarker) && len(got) > limit {
			t.Fatalf("truncateUTF8(%d) returned %d bytes", limit, len(got))
		}
	}
}

type logKey string

func (k logKey) GetKey() string { return string(k) }

func TestRPCFilePayloadsAreNeverLogged(t *testing.T) {
	for _, method := range []string{"storage.ManageStorage", "storage.ApplyUpload", "storage.ConfirmUpload", "admin.ManageStorage", "media.PreUpload", "media.InspectFile", "media.Get", "media.CompleteUpload", "storage.PresignDownload", "user.ApplyAvatarUpload", "metakv.Get", "metakv.Put", "metakv.Watch", "metakv.WatchStream"} {
		t.Run(method, func(t *testing.T) {
			buf := captureLogs(t)
			ctx := lrpcctx.NewContext(t.Context())
			ctx.ServiceName = method
			logger := &accessLog{}
			req := wrapperspb.String("sensitive-object")
			logger.Call4S(ctx, []reflect.Value{reflect.ValueOf(ctx), reflect.ValueOf(logKey("config/storage/object_storage")), reflect.ValueOf(req)}, nil)
			logger.AfterCall4S(ctx, nil, []reflect.Value{reflect.ValueOf(req)}, nil)
			record := findRPCRecord(t, buf.Bytes(), method)
			if record["payload_omitted"] != "file_credentials" || record["req"] != nil || record["rsp"] != nil || strings.Contains(buf.String(), "sensitive-object") {
				t.Fatal("file payload exposed")
			}
		})
	}
	if payloadOmission("metakv.Get", []reflect.Value{reflect.ValueOf(logKey("config/other/general"))}) != "" {
		t.Fatal("unrelated settings omitted")
	}
}

func TestRawHTTPAlwaysOmitsPayload(t *testing.T) {
	if payloadOmission("orders.Notify", []reflect.Value{reflect.ValueOf(&rawhttp.RawReq{})}) != "raw_http" {
		t.Fatal("raw request headers and body must stay out of logs")
	}
}
