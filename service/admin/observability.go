package admin

import (
	"context"
	"errors"
	"math"
	"sort"
	"strconv"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/logquery"
	"github.com/nyan233/airim/service/admin/client/pb"
	"google.golang.org/protobuf/proto"
)

func queryWindow(start, end string, fallback time.Duration) (logquery.Options, error) {
	if start == "" && end == "" {
		now := time.Now()
		return logquery.Options{Start: now.Add(-fallback), End: now}, nil
	}
	from, err1 := time.Parse(time.RFC3339Nano, start)
	to, err2 := time.Parse(time.RFC3339Nano, end)
	if err1 != nil || err2 != nil || !from.Before(to) || to.Sub(from) > 24*time.Hour {
		return logquery.Options{}, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid time range (maximum 24 hours)")
	}
	return logquery.Options{Start: from, End: to}, nil
}

func queryError(err error) error {
	if errors.Is(err, logquery.ErrInvalidQuery) {
		return reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid query filters or cursor")
	}
	return err
}

func (s *Server) ListRequestTraces(ctx context.Context, req *pb.ListRequestTracesRequest) (*pb.ListRequestTracesResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), tracesRead); err != nil {
		return nil, err
	}
	opts, err := queryWindow(req.GetStartTime(), req.GetEndTime(), 24*time.Hour)
	if err != nil {
		return nil, err
	}
	if req.GetLimit() > 100 {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "trace limit exceeds 100")
	}
	opts.Limit = int(req.GetLimit())
	if opts.Limit == 0 {
		opts.Limit = 50
	}
	if s.logs == nil {
		return nil, reject(pb.ErrorCode_ADMIN_UNAVAILABLE, "log backend is not configured")
	}
	page, err := s.logs.ListTraces(ctx, logquery.TraceListOptions{
		Options: opts, IncludeProbes: req.GetIncludeProbes(), Cursor: req.GetCursor(),
		Service: strings.TrimSpace(req.Service), Operation: strings.TrimSpace(req.Operation),
		MinDurationMS: req.MinDurationMs, MaxDurationMS: req.MaxDurationMs, HasError: req.HasError,
	})
	if err != nil {
		return nil, queryError(err)
	}
	return traceSummaries(page), nil
}

func traceSummaries(page logquery.SearchPage) *pb.ListRequestTracesResponse {
	out := &pb.ListRequestTracesResponse{NextCursor: page.NextCursor, Truncated: page.Truncated}
	// Reserve room for each bounded request ID, timestamp, counts and framing
	// even when a very long HTTP path exhausts the budget for entry spans.
	remaining := (512 << 10) - 256*(len(page.Entries)+1)
	for _, row := range page.Entries {
		if !loggedRequestID.MatchString(row["req_id"]) {
			out.Truncated = true
			continue
		}
		span, _ := readSpan(row)
		spans, _ := strconv.ParseUint(row["spans"], 10, 32)
		failures, _ := strconv.ParseUint(row["errors"], 10, 32)
		roots, _ := strconv.ParseUint(row["roots"], 10, 32)
		item := &pb.TraceSummary{
			RequestId: row["req_id"], LastSeen: row["last_seen"], Entry: span,
			SpanCount: uint32(spans), ErrorCount: uint32(failures), RootCount: uint32(roots),
		}
		if size := proto.Size(span) + 8; size > remaining {
			item.Entry = nil
			out.Truncated = true
		} else {
			remaining -= size
		}
		if row["match_call_id"] != "" {
			match := logquery.Entry{}
			for key, field := range row {
				if name, ok := strings.CutPrefix(key, "match_"); ok {
					match[name] = field
				}
			}
			matched, _ := readSpan(match)
			if size := proto.Size(matched) + 8; size > remaining {
				out.Truncated = true
			} else {
				item.MatchedSpan = matched
				remaining -= size
			}
		}
		out.Traces = append(out.Traces, item)
	}
	return out
}

func (s *Server) QueryRequestTrace(ctx context.Context, req *pb.TraceRequest) (*pb.TraceResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), tracesRead); err != nil {
		return nil, err
	}
	if !loggedRequestID.MatchString(req.GetRequestId()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid request ID")
	}
	opts, err := queryWindow(req.StartTime, req.EndTime, 24*time.Hour)
	if err != nil {
		return nil, err
	}
	if s.logs == nil {
		return nil, reject(pb.ErrorCode_ADMIN_UNAVAILABLE, "log backend is not configured")
	}
	page, err := s.logs.TraceEntries(ctx, req.RequestId, opts)
	if err != nil {
		return nil, queryError(err)
	}
	return buildTrace(page), nil
}

func (s *Server) QueryLogs(ctx context.Context, req *pb.QueryLogsRequest) (*pb.QueryLogsResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), logsRead); err != nil {
		return nil, err
	}
	opts, err := queryWindow(req.GetStartTime(), req.GetEndTime(), 15*time.Minute)
	if err != nil {
		return nil, err
	}
	opts.Limit = int(req.GetLimit())
	if opts.Limit == 0 {
		opts.Limit = 50
	}
	if s.logs == nil {
		return nil, reject(pb.ErrorCode_ADMIN_UNAVAILABLE, "log backend is not configured")
	}
	page, err := s.logs.Search(ctx, logquery.SearchOptions{
		Options: opts, Service: req.Service, Instance: req.Instance, Level: req.Level,
		RequestID: req.RequestId, CallID: req.CallId, Keyword: req.Keyword,
		IncludeAccess: req.IncludeAccess, Cursor: req.Cursor,
	})
	if err != nil {
		return nil, queryError(err)
	}
	out := &pb.QueryLogsResponse{NextCursor: page.NextCursor, Truncated: page.Truncated}
	for _, entry := range page.Entries {
		out.Entries = append(out.Entries, &pb.LogEntry{Fields: entry})
	}
	return out, nil
}

func readSpan(entry logquery.Entry) (*pb.TraceSpan, time.Time) {
	duration, err := strconv.ParseFloat(entry["duration_ms"], 64)
	if err != nil || math.IsNaN(duration) || duration < 0 || duration >= float64(math.MaxInt64)/1e6 ||
		!logquery.ValidCallID(entry["call_id"]) {
		return nil, time.Time{}
	}
	start, err := time.Parse(time.RFC3339Nano, entry["start_time"])
	estimated := err != nil
	if estimated {
		// Older access logs only have the completion timestamp.
		end, err := time.Parse(time.RFC3339Nano, entry["_time"])
		if err != nil {
			return nil, time.Time{}
		}
		start = end.Add(-time.Duration(math.Round(duration * 1e6)))
	}
	httpStatus, _ := strconv.ParseUint(entry["http_status"], 10, 32)
	code, _ := strconv.ParseInt(entry["error_code"], 10, 32)
	status := entry["status"]
	if code != 0 || httpStatus >= 400 || status == "error" {
		status = "error"
	} else if httpStatus != 0 || status == "ok" {
		status = "ok"
	} else {
		status = "unknown"
	}
	return &pb.TraceSpan{
		CallId: entry["call_id"], CallFromId: entry["call_from_id"],
		Service: entry["service"], Instance: entry["instance"], FromService: entry["from_service"],
		RpcMethod: entry["rpc_method"], HttpMethod: entry["http_method"], HttpPath: entry["http_path"],
		HttpStatus: uint32(httpStatus), Status: status, ErrorSource: entry["error_source"], ErrorCode: int32(code),
		StartTime: start.UTC().Format(time.RFC3339Nano), EstimatedStart: estimated, DurationMs: duration,
	}, start
}

func buildTrace(page logquery.Page) *pb.TraceResponse {
	out := &pb.TraceResponse{Truncated: page.Truncated}
	starts := make(map[string]time.Time, len(page.Entries))
	var first time.Time
	size := 0
	for _, entry := range page.Entries {
		span, start := readSpan(entry)
		if span == nil {
			out.Skipped++
			continue
		}
		if _, duplicate := starts[span.CallId]; duplicate {
			continue
		}
		size += proto.Size(span) + 16 // Allow for offset_ms, parent_missing and framing.
		if size > 512<<10 {
			out.Truncated = true
			break
		}
		if first.IsZero() || start.Before(first) {
			first = start
		}
		starts[span.CallId] = start
		out.Spans = append(out.Spans, span)
	}
	for _, span := range out.Spans {
		_, present := starts[span.CallFromId]
		span.ParentMissing = span.CallFromId != "0" && !present
		span.OffsetMs = float64(starts[span.CallId].Sub(first)) / float64(time.Millisecond)
	}
	sort.SliceStable(out.Spans, func(i, j int) bool {
		return out.Spans[i].OffsetMs < out.Spans[j].OffsetMs
	})
	return out
}
