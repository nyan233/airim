package logquery

import (
	"context"
	"errors"
	"fmt"
	"math"
	"regexp"
	"strconv"
	"strings"
	"time"
)

// Only the two completion records represent spans. Application logs can have
// the same correlation IDs and must remain visible in a normal search.
const accessFilter = `((module:="rpc" _msg:="rpc") or (module:="http" _msg:="http"))`
const failedCall = `(status:="error" or http_status:>=400 or error_code:>0 or error_code:<0)`
const spanFields = "_time,start_time,duration_ms,call_id,call_from_id,service,instance,from_service," +
	"rpc_method,http_method,http_path,http_status,status,error_source,error_code"

const (
	maxLogPageBytes = 512 << 10
	maxTies         = 10000
)

var ErrInvalidQuery = errors.New("invalid observability query")

func validWindow(opts Options) bool {
	return !opts.Start.Before(time.Unix(0, 0)) && opts.Start.Before(opts.End) &&
		opts.End.Sub(opts.Start) <= 24*time.Hour && !opts.End.After(time.Unix(0, math.MaxInt64))
}

// TraceEntries projects metadata in VictoriaLogs, so log payloads never enter
// the trace response. Prefer recent completions (usually including the root).
func (c *Client) TraceEntries(ctx context.Context, requestID string, opts Options) (Page, error) {
	filter, err := requestFilter(requestID)
	if err != nil || !validWindow(opts) {
		return Page{}, ErrInvalidQuery
	}
	opts.Limit = maxLimit
	query := filter + " " + accessFilter + " | fields " + spanFields +
		fmt.Sprintf(" | sort by (_time desc) limit %d", opts.Limit+1)
	return c.execute(ctx, query, opts)
}

type TraceListOptions struct {
	Options
	Cursor                       string
	IncludeProbes                bool
	Service, Operation           string
	MinDurationMS, MaxDurationMS *float64
	HasError                     *bool
}

func (o TraceListOptions) spanFilter() string {
	var span []string
	if o.Service != "" {
		span = append(span, "service:="+strconv.Quote(o.Service))
	}
	if o.Operation != "" {
		pattern := strconv.Quote("(?i)" + regexp.QuoteMeta(o.Operation))
		span = append(span, "(rpc_method:~"+pattern+" or http_path:~"+pattern+")")
	}
	return strings.Join(span, " ")
}

func (o TraceListOptions) durationFilter(field string) string {
	lower := 0.0
	if o.MinDurationMS != nil {
		lower = *o.MinDurationMS
	}
	predicate := field + ":>=" + strconv.FormatFloat(lower, 'f', -1, 64)
	if o.MaxDurationMS != nil {
		predicate += " " + field + ":<=" + strconv.FormatFloat(*o.MaxDurationMS, 'f', -1, 64)
	}
	return predicate
}

// Select matching requests in stats, without dropping other spans from their
// counts, error status, entry or last completion time.
func (o TraceListOptions) filters() (stats, filter string, err error) {
	if len(o.Service) > 128 || len(o.Operation) > 512 {
		return "", "", ErrInvalidQuery
	}
	for _, ms := range []*float64{o.MinDurationMS, o.MaxDurationMS} {
		if ms != nil && (math.IsNaN(*ms) || *ms < 0 || *ms >= float64(math.MaxInt64)/1e6) {
			return "", "", ErrInvalidQuery
		}
	}
	if o.MinDurationMS != nil && o.MaxDurationMS != nil && *o.MinDurationMS > *o.MaxDurationMS {
		return "", "", ErrInvalidQuery
	}

	var trace []string
	if span := o.spanFilter(); span != "" {
		stats += ", row_max(duration_ms, " + spanFields + ") if(" + span + ") as matched"
		// VictoriaLogs returns an empty JSON object for groups with no match.
		trace = append(trace, `matched:!="{}"`)
	}
	if o.MinDurationMS != nil || o.MaxDurationMS != nil {
		stats += `, max(duration_ms) if(call_from_id:="0") as elapsed`
		trace = append(trace, "roots:=1", o.durationFilter("elapsed"))
	}
	if o.HasError != nil {
		if *o.HasError {
			trace = append(trace, "errors:>0")
		} else {
			trace = append(trace, "errors:=0")
		}
	}
	if len(trace) > 0 {
		filter = " | filter " + strings.Join(trace, " ")
	}
	return stats, filter, nil
}

// Keep both bounds fixed. Reducing the upper bound before grouping would
// bring older spans of an already listed request back on subsequent pages.
func (o *TraceListOptions) resume() (time.Time, int, error) {
	if o.Cursor == "" {
		return time.Time{}, 0, nil
	}
	if len(o.Cursor) > 72 {
		return time.Time{}, 0, ErrInvalidQuery
	}
	parts := strings.Split(o.Cursor, ":")
	if len(parts) != 4 {
		return time.Time{}, 0, ErrInvalidQuery
	}
	var times [3]time.Time
	for i := range times {
		value, err := strconv.ParseInt(parts[i], 10, 64)
		if err != nil {
			return time.Time{}, 0, ErrInvalidQuery
		}
		times[i] = time.Unix(0, value).UTC()
	}
	n, err := strconv.Atoi(parts[3])
	if err != nil || n < 1 || n > maxTies || times[2].Before(times[0]) || !times[2].Before(times[1]) {
		return time.Time{}, 0, ErrInvalidQuery
	}
	o.Start, o.End = times[0], times[1]
	return times[2], n, nil
}

// A rare service may have no spans for hours. After an underfilled batch,
// check whether the rest fits in a single ID set. Each predicate is necessary
// independently: the matching service, root and failure can be different calls.
// The limit is only used for sizing. A capped ID set is never used for results.
func (c *Client) sparseCandidates(ctx context.Context, opts TraceListOptions, valid string, end time.Time) (predicate string, fits bool, err error) {
	var probes []string
	if span := opts.spanFilter(); span != "" {
		probes = append(probes, span)
	}
	if opts.HasError != nil && *opts.HasError {
		probes = append(probes, failedCall)
	}
	if opts.MinDurationMS != nil || opts.MaxDurationMS != nil {
		probes = append(probes, `call_from_id:="0" `+opts.durationFilter("duration_ms"))
	}
	if len(probes) == 0 {
		probes = append(probes, "")
	}
	// Roughly one 15-minute batch at ten million requests per day.
	const capIDs = 128 * 1024
	for _, probe := range probes {
		source := strings.TrimSpace(probe + " " + valid)
		query := source + fmt.Sprintf(" | uniq by (req_id) limit %d | stats count() as candidates", capIDs+1)
		page, err := c.execute(ctx, query, Options{Start: opts.Start, End: end, Limit: 1})
		if err != nil {
			return "", false, err
		}
		if len(page.Entries) != 1 {
			return "", false, errors.New("VictoriaLogs returned no trace candidate count")
		}
		n, err := strconv.ParseUint(page.Entries[0]["candidates"], 10, 64)
		if err != nil {
			return "", false, errors.New("VictoriaLogs returned an invalid trace candidate count")
		}
		if n == 0 {
			return "", true, nil
		}
		if n <= capIDs {
			return source, true, nil
		}
	}
	return "", false, nil
}

type traceListQuery struct {
	access, valid, summary, projection string
}

func (opts TraceListOptions) listQuery(stats, filter string) traceListQuery {
	access := accessFilter + ` call_id:~"^[1-9][0-9]{0,19}$"`
	if !opts.IncludeProbes {
		access += ` not (call_from_id:="0" from_service:="mqctl" rpc_method:="mq.GetNodeStatus" status:="ok")`
	}
	summary := ` | stats by (req_id) max(_time) as _time, count_uniq(call_id) as spans,` +
		` count_uniq(call_id) if` + failedCall + ` as errors,` +
		` count_uniq(call_id) if(call_from_id:="0") as roots,` +
		` row_max(_time, ` + spanFields + `) if(call_from_id:="0") as entry` + stats + filter
	projection := " | rename _time as last_seen | unpack_json from entry | delete entry"
	if opts.Service != "" || opts.Operation != "" {
		projection += ` | unpack_json from matched result_prefix "match_" | delete matched`
	}

	return traceListQuery{
		access: access, valid: access + " req_id:~" + strconv.Quote(requestIDPattern.String()),
		summary: summary, projection: projection,
	}
}

func (q traceListQuery) batch(window Options, lower, upper time.Time, source string, skip int) string {
	query := q.valid + q.summary
	if !lower.Equal(window.Start) || !upper.Equal(window.End) {
		// Keep candidate IDs inside VictoriaLogs. Restricting the outer query's
		// time range would lose earlier calls and errors.
		from := strconv.Quote(lower.UTC().Format(time.RFC3339Nano))
		to := strconv.Quote(upper.UTC().Format(time.RFC3339Nano))
		candidates := "_time:[" + from + "," + to + ") " + source + " | fields req_id"
		query = "req_id:in(" + candidates + ") " + q.access + q.summary
		// A request may have spans in several batches. Only its last
		// completion determines the batch that can emit it.
		query += " | filter _time:<=" + strconv.Quote(upper.Add(-time.Nanosecond).UTC().Format(time.RFC3339Nano)) +
			" _time:>=" + from
	}
	return query + fmt.Sprintf(" | sort by (_time desc, req_id) offset %d limit %d", skip, window.Limit) + q.projection
}

// ListTraces pages by the last completion, including asynchronous spans and
// requests whose root is outside the window. Only candidate selection moves
// backwards. The summary for each candidate always uses the full interval.
func (c *Client) ListTraces(ctx context.Context, opts TraceListOptions) (SearchPage, error) {
	last, offset, err := opts.resume()
	if err != nil || !validWindow(opts.Options) || opts.Limit < 1 || opts.Limit > 100 {
		return SearchPage{}, ErrInvalidQuery
	}
	stats, filter, err := opts.filters()
	if err != nil {
		return SearchPage{}, err
	}
	ctx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	q := opts.listQuery(stats, filter)
	upper, skip := opts.End, offset
	if !last.IsZero() {
		upper = last.Add(time.Nanosecond)
	}
	// Start small on unfiltered pages. Selective filters usually need more
	// candidates. The width affects work per round, never which IDs qualify.
	width := time.Second
	if filter != "" {
		width = 2 * time.Minute
	}
	out := SearchPage{}
	for round := 0; upper.After(opts.Start); round++ {
		lower := upper.Add(-min(width, upper.Sub(opts.Start)))
		source := q.valid
		// Probe once after an underfilled first batch, unless the next
		// batch already covers the rest of the window.
		if round == 1 && lower.After(opts.Start) {
			probe, fits, err := c.sparseCandidates(ctx, opts, q.valid, upper)
			if err != nil {
				return SearchPage{}, err
			}
			if fits {
				if probe == "" {
					break
				}
				source, lower = probe, opts.Start
			}
		}
		pageOpts := opts.Options
		pageOpts.Limit = opts.Limit + 1 - len(out.Entries)
		page, err := c.execute(ctx, q.batch(pageOpts, lower, upper, source, skip), pageOpts)
		if err != nil {
			return SearchPage{}, err
		}
		out.Entries = append(out.Entries, page.Entries...)
		if len(out.Entries) > opts.Limit {
			break
		}
		upper, skip = lower, 0
		width = min(width*8, 15*time.Minute)
	}
	if len(out.Entries) <= opts.Limit {
		return out, nil
	}
	out.Entries = out.Entries[:opts.Limit]
	stamp := out.Entries[len(out.Entries)-1]["last_seen"]
	at, err := time.Parse(time.RFC3339Nano, stamp)
	if err != nil || at.Before(opts.Start) || !at.Before(opts.End) {
		return SearchPage{}, errors.New("VictoriaLogs returned an invalid trace timestamp")
	}
	if !at.Equal(last) {
		offset = 0
	}
	for i := len(out.Entries) - 1; i >= 0 && out.Entries[i]["last_seen"] == stamp; i-- {
		offset++
	}
	if offset > maxTies {
		out.Truncated = true
	} else {
		out.NextCursor = fmt.Sprintf("%d:%d:%d:%d", opts.Start.UnixNano(), opts.End.UnixNano(), at.UnixNano(), offset)
	}
	return out, nil
}

type SearchOptions struct {
	Options
	Service, Instance, Level   string
	RequestID, CallID, Keyword string
	IncludeAccess              bool
	Cursor                     string
}

type SearchPage struct {
	Entries    []Entry
	NextCursor string
	Truncated  bool
}

func (o SearchOptions) filter() (string, error) {
	if len(o.Service) > 128 || len(o.Instance) > 256 || len(o.Keyword) > 512 ||
		(o.RequestID != "" && !requestIDPattern.MatchString(o.RequestID)) ||
		(o.CallID != "" && !ValidCallID(o.CallID)) {
		return "", ErrInvalidQuery
	}
	switch o.Level {
	case "", "debug", "info", "warn", "error":
	default:
		return "", ErrInvalidQuery
	}
	var filters []string
	for _, field := range []struct{ key, value string }{
		{"service", o.Service}, {"instance", o.Instance}, {"level", o.Level},
		{"req_id", o.RequestID}, {"call_id", o.CallID},
	} {
		if field.value != "" {
			filters = append(filters, field.key+":="+strconv.Quote(field.value))
		}
	}
	if o.Keyword != "" {
		term := "*" + strconv.Quote(o.Keyword) + "*"
		filters = append(filters, "(_msg:"+term+" or error:"+term+")")
	}
	if !o.IncludeAccess {
		filters = append(filters, "not "+accessFilter)
	}
	if len(filters) == 0 {
		return "*", nil
	}
	return strings.Join(filters, " "), nil
}

// The cursor pins the lower bound. Seek to the last nanosecond and skip only
// the rows already returned at that timestamp, even when a page was shortened.
func (o *SearchOptions) resume() (int, error) {
	if o.Cursor == "" {
		return 0, nil
	}
	if len(o.Cursor) > 48 {
		return 0, ErrInvalidQuery
	}
	start, rest, _ := strings.Cut(o.Cursor, ":")
	last, skip, _ := strings.Cut(rest, ":")
	from, err1 := strconv.ParseInt(start, 10, 64)
	to, err2 := strconv.ParseInt(last, 10, 64)
	n, err3 := strconv.Atoi(skip)
	if err1 != nil || err2 != nil || err3 != nil || n < 1 || n > maxTies {
		return 0, ErrInvalidQuery
	}
	o.Start, o.End = time.Unix(0, from), time.Unix(0, to).Add(time.Nanosecond)
	return n, nil
}

func (c *Client) Search(ctx context.Context, opts SearchOptions) (SearchPage, error) {
	filter, err := opts.filter()
	if err != nil {
		return SearchPage{}, err
	}
	offset, err := opts.resume()
	if err != nil || !validWindow(opts.Options) || opts.Limit < 1 || opts.Limit > 100 {
		return SearchPage{}, ErrInvalidQuery
	}
	query := fmt.Sprintf("%s | sort by (_time desc, _stream_id, instance, req_id, call_id, _msg) offset %d limit %d", filter, offset, opts.Limit+1)
	page, err := c.execute(ctx, query, opts.Options)
	if err != nil {
		return SearchPage{}, err
	}
	out := SearchPage{}
	remaining := maxLogPageBytes
	for _, entry := range page.Entries {
		for key, value := range entry {
			remaining -= len(key) + len(value) + 12
		}
		if remaining < 0 {
			if len(out.Entries) > 0 {
				break
			}
			// Ensure an oversized first record cannot stall pagination.
			entry = abbreviated(entry)
			out.Truncated = true
		}
		out.Entries = append(out.Entries, entry)
	}
	if page.Truncated || len(out.Entries) < len(page.Entries) {
		last := out.Entries[len(out.Entries)-1]["_time"]
		at, err := time.Parse(time.RFC3339Nano, last)
		if err != nil {
			return SearchPage{}, errors.New("VictoriaLogs returned an invalid timestamp")
		}
		skip := 0
		if at.Add(time.Nanosecond).Equal(opts.End) {
			skip = offset
		}
		for i := len(out.Entries) - 1; i >= 0 && out.Entries[i]["_time"] == last; i-- {
			skip++
		}
		if skip > maxTies {
			out.Truncated = true
		} else {
			out.NextCursor = fmt.Sprintf("%d:%d:%d", opts.Start.UnixNano(), at.UnixNano(), skip)
		}
	}
	return out, nil
}

func abbreviated(entry Entry) Entry {
	out := Entry{}
	for _, field := range []string{"_time", "_msg", "level", "service", "instance", "req_id", "call_id", "error"} {
		if value := entry[field]; value != "" {
			if len(value) > 4096 {
				value = strings.ToValidUTF8(value[:4096], "") + "…"
			}
			out[field] = value
		}
	}
	return out
}
