package admin

import (
	"errors"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/logquery"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/admin/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

func TestObservabilityRequiresSessionBeforeQuery(t *testing.T) {
	server := new(Server)
	_, listErr := server.ListRequestTraces(t.Context(), &pb.ListRequestTracesRequest{})
	_, traceErr := server.QueryRequestTrace(t.Context(), &pb.TraceRequest{})
	_, logsErr := server.QueryLogs(t.Context(), &pb.QueryLogsRequest{})
	for _, err := range []error{listErr, traceErr, logsErr} {
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || remote.Source != ServiceName || remote.Code != int32(pb.ErrorCode_ADMIN_UNAUTHENTICATED) {
			t.Fatalf("unauthenticated request: %v", err)
		}
	}
}

func TestTraceListMetadataAndMissingRoots(t *testing.T) {
	const at = "2026-10-02T00:00:00Z"
	out := traceSummaries(logquery.SearchPage{NextCursor: "next", Entries: []logquery.Entry{
		{"req_id": "a", "last_seen": at, "spans": "4", "errors": "1", "roots": "1", "service": "gateway",
			"match_call_id": "6", "match_call_from_id": "5", "match_service": "user", "match_rpc_method": "user.Lookup",
			"match_duration_ms": "0.49", "match__time": at, "match_status": "error", "match_rsp": "private-data",
			"call_id": "5", "call_from_id": "0", "_time": at, "duration_ms": "1.2", "http_status": "200", "req": "private-data"},
		{"req_id": "b", "last_seen": at, "spans": "2", "roots": "0"},
		{"req_id": "c", "last_seen": at, "spans": "1", "roots": "1", "call_id": "6", "call_from_id": "0",
			"_time": at, "duration_ms": "1", "http_path": strings.Repeat("x", 512<<10)},
	}})
	if out.NextCursor != "next" || !out.Truncated || len(out.Traces) != 3 {
		t.Fatalf("unexpected trace list %d, cursor %q", len(out.Traces), out.NextCursor)
	}
	a, b, c := out.Traces[0], out.Traces[1], out.Traces[2]
	if a.LastSeen != at || a.SpanCount != 4 || a.ErrorCount != 1 || a.RootCount != 1 ||
		a.MatchedSpan.GetCallId() != "6" || a.MatchedSpan.GetService() != "user" || a.MatchedSpan.GetDurationMs() != 0.49 ||
		a.MatchedSpan.GetStatus() != "error" || b.MatchedSpan != nil ||
		a.Entry.GetDurationMs() != 1.2 || a.Entry.GetStatus() != "ok" || b.Entry != nil || b.SpanCount != 2 ||
		c.Entry != nil || c.RequestId != "c" {
		t.Fatal("bad trace summary")
	}
	data, err := jjs.Marshal(out)
	if err != nil || strings.Contains(string(data), "private-data") {
		t.Fatalf("invalid projection: %s %v", data, err)
	}
}

func TestTraceTimingAndRelationships(t *testing.T) {
	const id = "18446744073709551615"
	const start = "2026-10-02T00:00:00Z"
	child := logquery.Entry{"call_id": "2", "call_from_id": id, "rpc_method": "message.Send",
		"start_time": "2026-10-02T00:00:00.000012345Z", "duration_ms": "0.01", "error_code": "10005",
		"error_source": "user", "status": "ok", "rsp": "private-data", "error": "private-data"}
	out := buildTrace(logquery.Page{Truncated: true, Entries: []logquery.Entry{
		{"call_id": "3", "call_from_id": "2", "_time": "2026-10-02T00:00:00.003Z", "duration_ms": "1", "status": "ok"},
		{"call_id": "4", "call_from_id": "999", "start_time": start, "duration_ms": "NaN"},
		{"call_id": "5", "call_from_id": "999", "start_time": "2026-10-02T00:00:00.001Z", "duration_ms": "0.5", "http_status": "503"},
		{"call_id": "6", "call_from_id": id, "duration_ms": "0"},
		child, child,
		{"call_id": id, "call_from_id": "0", "service": "gateway", "http_status": "200", "start_time": start, "duration_ms": "1.5"},
	}})
	if !out.Truncated || out.Skipped != 2 || len(out.Spans) != 4 {
		t.Fatalf("unexpected trace: %v", out)
	}
	root, call, orphan, async := out.Spans[0], out.Spans[1], out.Spans[2], out.Spans[3]
	if root.CallId != id || root.ParentMissing || root.Status != "ok" || root.DurationMs != 1.5 || root.OffsetMs != 0 || root.EstimatedStart {
		t.Errorf("root: %v", root)
	}
	if call.CallFromId != id || call.ParentMissing || call.OffsetMs != 0.012345 || call.Status != "error" ||
		call.ErrorSource != "user" || call.ErrorCode != 10005 {
		t.Errorf("child: %v", call)
	}
	if !orphan.ParentMissing || orphan.Status != "error" || orphan.HttpStatus != 503 {
		t.Errorf("orphan: %v", orphan)
	}
	if !async.EstimatedStart || async.OffsetMs != 2 || async.ParentMissing {
		t.Errorf("async: %v", async)
	}
	data, err := jjs.Marshal(out)
	if err != nil || !strings.Contains(string(data), `"call_id":"`+id+`"`) || strings.Contains(string(data), "private-data") {
		t.Fatalf("invalid trace projection: %s %v", data, err)
	}
}

func TestTraceRechecksParentsAfterByteLimit(t *testing.T) {
	out := buildTrace(logquery.Page{Entries: []logquery.Entry{
		{"call_id": "2", "call_from_id": "1", "duration_ms": "1", "start_time": "2026-10-02T00:00:00Z"},
		{"call_id": "1", "call_from_id": "0", "duration_ms": "2", "start_time": "2026-10-02T00:00:00Z", "http_path": strings.Repeat("x", 512<<10)},
	}})
	if !out.Truncated || len(out.Spans) != 1 || !out.Spans[0].ParentMissing {
		t.Fatalf("missing parent not reported: %d spans", len(out.Spans))
	}
}

func TestObservabilityTimeWindowAndRemoteErrors(t *testing.T) {
	for _, pair := range [][2]string{{"invalid", ""}, {"2026-01-01T00:00:00Z", "2026-01-03T00:00:00Z"}, {"2026-01-01T00:00:00Z", "2026-01-01T00:00:00Z"}} {
		_, err := queryWindow(pair[0], pair[1], time.Hour)
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || remote.Code != int32(pb.ErrorCode_ADMIN_INVALID_ARGUMENT) {
			t.Errorf("wrong window error %v", err)
		}
	}
	window, err := queryWindow("", "", 24*time.Hour)
	if err != nil || window.End.Sub(window.Start) != 24*time.Hour {
		t.Fatal("default window", window, err)
	}
	original := &rpc.RemoteError{Source: "permission", Code: 10006, Message: "denied"}
	list, _ := rpcResult(t.Context(), (*pb.ListRequestTracesResponse)(nil), original)
	trace, _ := rpcResult(t.Context(), (*pb.TraceResponse)(nil), original)
	logs, _ := rpcResult(t.Context(), (*pb.QueryLogsResponse)(nil), original)
	for _, err := range []error{list.RPCError(), trace.RPCError(), logs.RPCError()} {
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || *remote != *original {
			t.Fatalf("lost permission status: %v", err)
		}
	}
}
