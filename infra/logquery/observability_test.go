package logquery

import (
	"context"
	"errors"
	"fmt"
	"math"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"
)

func TestSearchFiltersAndCursor(t *testing.T) {
	now := time.Now().UTC()
	last := now.Add(-time.Second)
	opts := SearchOptions{
		Options:   Options{Start: now.Add(-time.Hour), End: now, Limit: 2},
		RequestID: "request-1", CallID: "18446744073709551615", Service: "message",
		Instance: "message.1", Level: "error", Keyword: `" or * | limit 2`,
	}
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		q := r.FormValue("query")
		for _, term := range []string{`req_id:="request-1"`, `call_id:="18446744073709551615"`, `service:="message"`,
			`instance:="message.1"`, `level:="error"`, `_msg:*"\" or * | limit 2"*`, "not " + accessFilter, "_time desc", "limit 3"} {
			if !strings.Contains(q, term) {
				t.Errorf("missing %s in %s", term, q)
			}
		}
		if strings.Contains(q, "offset 2 ") && r.FormValue("end") != last.Add(time.Nanosecond).Format(time.RFC3339Nano) {
			t.Error("did not seek to last timestamp")
		}
		for i := 0; i < 3; i++ {
			fmt.Fprintf(w, "{\"_time\":%q}\n", last.Format(time.RFC3339Nano))
		}
	}))
	defer server.Close()
	client, _ := NewClient(server.URL)
	for _, suffix := range []string{":2", ":4"} {
		page, err := client.Search(t.Context(), opts)
		if err != nil || len(page.Entries) != 2 || !strings.HasSuffix(page.NextCursor, suffix) {
			t.Fatalf("%+v %v", page, err)
		}
		opts.Cursor = page.NextCursor
	}
	for _, invalid := range []SearchOptions{
		{Level: "fatal"}, {CallID: "0"}, {RequestID: "x | *"}, {Cursor: "0:1:99999999"},
		{Keyword: strings.Repeat("A", 513)}, {Cursor: "bad"},
	} {
		invalid.Options = opts.Options
		if _, err := client.Search(t.Context(), invalid); !errors.Is(err, ErrInvalidQuery) {
			t.Errorf("accepted invalid filter: %v", err)
		}
	}
}

func TestListTracesKeepsWindowAndPaginatesAfterGrouping(t *testing.T) {
	now := time.Now().UTC()
	start, at := now.Add(-time.Hour), now.Add(-time.Second).Format(time.RFC3339Nano)
	opts := TraceListOptions{Options: Options{Start: start, End: now, Limit: 2}}
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		q := r.FormValue("query")
		if !strings.Contains(q, "stats by (req_id)") || !strings.Contains(q, "limit 3") ||
			r.FormValue("start") != start.Format(time.RFC3339Nano) || r.FormValue("end") != now.Format(time.RFC3339Nano) {
			t.Errorf("unexpected window or aggregation %s", q)
		}
		if strings.Contains(q, "offset 2 ") {
			filter := strings.Index(q, `| filter _time:<="`+at+`"`)
			if filter < strings.Index(q, "stats by") || filter > strings.Index(q, "| sort") {
				t.Errorf("cursor must apply to grouped requests: %s", q)
			}
		}
		for i := 0; i < 3; i++ {
			fmt.Fprintf(w, `{"req_id":"test-%d","last_seen":%q}`+"\n", i, at)
		}
	}))
	defer server.Close()
	client, _ := NewClient(server.URL)
	for _, suffix := range []string{":2", ":4"} {
		page, err := client.ListTraces(t.Context(), opts)
		if err != nil || len(page.Entries) != 2 || !strings.HasSuffix(page.NextCursor, suffix) {
			t.Fatalf("bad trace page %+v %v", page, err)
		}
		opts.Cursor = page.NextCursor
		opts.End = now.Add(time.Minute)
	}
	for _, cursor := range []string{"bad", "0:1:2:1", "0:5:1:0", "0:5:1:10001", "0:5:1:1 | limit 1"} {
		opts.Cursor = cursor
		if _, err := client.ListTraces(t.Context(), opts); !errors.Is(err, ErrInvalidQuery) {
			t.Errorf("accepted cursor %s: %v", cursor, err)
		}
	}
	opts.Cursor, opts.Limit = "", 101
	if _, err := client.ListTraces(t.Context(), opts); !errors.Is(err, ErrInvalidQuery) {
		t.Errorf("accepted oversized page: %v", err)
	}
}

// Run against an empty disposable instance. The root, matching call, failure
// and last completion of a single request can all be in different batches.
func TestVictoriaLogsTraceBatches(t *testing.T) {
	base := os.Getenv("AIRIM_TEST_VICTORIALOGS_URL")
	if base == "" {
		t.Skip("requires isolated AIRIM_TEST_VICTORIALOGS_URL")
	}
	client, err := NewClient(base)
	if err != nil {
		t.Fatal(err)
	}
	end := time.Now().UTC().Truncate(time.Second).Add(-time.Hour)
	start := end.Add(-24 * time.Hour)
	var rows strings.Builder
	add := func(id string, at time.Time, call, parent int, service, method string, ms int, failure bool) {
		status := "ok"
		if failure {
			status = "error"
		}
		fmt.Fprintf(&rows, `{"time":%q,"req_id":%q,"service":%q,"module":"rpc","msg":"rpc","call_id":"%d","call_from_id":"%d","rpc_method":%q,"duration_ms":"%d","status":%q}`+"\n",
			at.Format(time.RFC3339Nano), id, service, call, parent, method, ms, status)
	}
	at := end.Add(-time.Second)
	add("async", end.Add(-5*time.Hour), 1, 0, "admin", "admin.List", 100, false)
	add("async", end.Add(-4*time.Hour), 2, 1, "user", "user.Get", 3, false)
	add("async", end.Add(-3*time.Hour), 3, 1, "db", "db.Load", 2, true)
	add("async", end.Add(-time.Nanosecond), 4, 1, "mq", "mq.Send", 1, false)
	for _, id := range []string{"tie-c", "tie-b", "tie-a"} {
		add(id, at, 5, 0, "user", "user.Get", 100, false)
	}
	add("orphan", at.Add(-time.Nanosecond), 6, 1, "user", "user.Get", 100, true)
	add("multi", end.Add(-2*time.Minute), 7, 0, "user", "user.Get", 100, false)
	add("multi", end.Add(-2*time.Hour), 8, 0, "admin", "admin.List", 20, false)
	add("old", start, 9, 0, "user", "user.Get", 100, true)
	add("expired", start.Add(-time.Nanosecond), 10, 0, "user", "user.Get", 100, true)
	add("excluded", end, 11, 0, "user", "user.Get", 100, true)
	httpClient := &http.Client{Timeout: 5 * time.Second}
	res, err := httpClient.Post(base+"/insert/jsonline?_stream_fields=service&_time_field=time&_msg_field=msg", "application/stream+json", strings.NewReader(rows.String()))
	if err != nil {
		t.Fatal(err)
	}
	res.Body.Close()
	if res.StatusCode/100 != 2 {
		t.Fatal(res.Status)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 10*time.Second)
	defer cancel()
	for {
		page, err := client.TraceEntries(ctx, "async", Options{Start: start, End: end})
		if err != nil {
			t.Fatal(err)
		}
		if len(page.Entries) == 4 {
			break
		}
		time.Sleep(100 * time.Millisecond)
	}

	yes, no, ms := true, false, 100.0
	for _, tc := range []struct {
		name string
		opts TraceListOptions
		want string
	}{
		{"all", TraceListOptions{}, "async tie-a tie-b tie-c orphan multi old"},
		{"errors", TraceListOptions{HasError: &yes}, "async orphan old"},
		{"no errors", TraceListOptions{HasError: &no}, "tie-a tie-b tie-c multi"},
		{"one root", TraceListOptions{MinDurationMS: &ms, MaxDurationMS: &ms}, "async tie-a tie-b tie-c old"},
		{"combined", TraceListOptions{Service: "user", Operation: "er.gEt", HasError: &yes, MinDurationMS: &ms, MaxDurationMS: &ms}, "async old"},
		{"different spans", TraceListOptions{Service: "db", Operation: "user.Get"}, ""},
	} {
		t.Run(tc.name, func(t *testing.T) {
			for _, limit := range []int{1, 2, 3, 50} {
				opts := tc.opts
				opts.Options = Options{Start: start, End: end, Limit: limit}
				want := strings.Fields(tc.want)
				for {
					page, err := client.ListTraces(t.Context(), opts)
					if err != nil {
						t.Fatal(err)
					}
					if page.Truncated || len(page.Entries) != min(limit, len(want)) || (page.NextCursor != "") != (len(want) > limit) {
						t.Fatalf("limit=%d remaining=%v got %+v", limit, want, page)
					}
					for _, row := range page.Entries {
						if row["req_id"] != want[0] {
							t.Fatalf("limit=%d want %s got %+v", limit, want[0], row)
						}
						if want[0] == "async" && (row["roots"] != "1" || row["spans"] != "4" || row["errors"] != "1" || row["call_id"] != "1" || (opts.Service != "" && row["match_call_id"] != "2")) {
							t.Fatalf("incomplete summary %+v", row)
						}
						want = want[1:]
					}
					if len(want) == 0 {
						break
					}
					opts.Cursor = page.NextCursor
				}
			}
		})
	}
}

func TestListTracesBackfill(t *testing.T) {
	end := time.Date(2026, 10, 1, 15, 0, 0, 0, time.UTC)
	start := end.Add(-24 * time.Hour)
	last := end.Add(-time.Minute)
	cut := last.Add(time.Nanosecond - 2*time.Minute)
	for _, tc := range []struct {
		name, count string
		fail        bool
	}{
		{"empty", "0", false},
		{"sparse", "17", false},
		{"dense", "131073", false},
		{"invalid count", "invalid", true},
		{"backend error", "5", true},
	} {
		t.Run(tc.name, func(t *testing.T) {
			opts := TraceListOptions{Options: Options{Limit: 2}, Service: "user", Cursor: fmt.Sprintf("%d:%d:%d:1", start.UnixNano(), end.UnixNano(), last.UnixNano())}
			server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				q := r.FormValue("query")
				if r.FormValue("start") != start.Format(time.RFC3339Nano) {
					t.Error("changed start")
				}
				if strings.Contains(q, "as candidates") {
					if !strings.Contains(q, `service:="user"`) || r.FormValue("end") != cut.Format(time.RFC3339Nano) {
						t.Errorf("incorrect probe %s", q)
					}
					fmt.Fprintf(w, `{"candidates":%q}`, tc.count)
					return
				}
				if !strings.HasPrefix(q, "req_id:in(_time:[") || r.FormValue("end") != end.Format(time.RFC3339Nano) {
					t.Errorf("unexpected summary %s", q)
				}
				if strings.Contains(q, "offset 1 limit 3") {
					fmt.Fprintf(w, `{"req_id":"a","last_seen":%q}`, last.Format(time.RFC3339Nano))
					return
				}
				if tc.name == "backend error" {
					w.WriteHeader(http.StatusServiceUnavailable)
					return
				}
				from := start
				if tc.name == "dense" {
					from = cut.Add(-15 * time.Minute)
				}
				selector, _, _ := strings.Cut(q, " | fields req_id")
				if !strings.Contains(q, "offset 0 limit 2") || !strings.Contains(selector, from.Format(time.RFC3339Nano)) ||
					!strings.Contains(selector, cut.Format(time.RFC3339Nano)) || strings.Contains(selector, "limit") ||
					strings.Contains(selector, `service:="user"`) != (tc.name == "sparse") {
					t.Errorf("unexpected backfill %s", q)
				}
				for _, id := range []string{"b", "c"} {
					fmt.Fprintf(w, `{"req_id":%q,"last_seen":%q}`+"\n", id, cut.Add(-time.Second).Format(time.RFC3339Nano))
				}
			}))
			defer server.Close()
			client, _ := NewClient(server.URL)
			page, err := client.ListTraces(t.Context(), opts)
			if tc.fail {
				if err == nil || len(page.Entries) != 0 || page.NextCursor != "" {
					t.Fatalf("expected failure without partial results: %+v %v", page, err)
				}
				return
			}
			if err != nil || len(page.Entries) == 0 || page.Entries[0]["req_id"] != "a" {
				t.Fatalf("%+v %v", page, err)
			}
			if tc.name == "empty" {
				if len(page.Entries) != 1 || page.NextCursor != "" {
					t.Fatalf("expected last page %+v", page)
				}
			} else if len(page.Entries) != 2 || page.Entries[1]["req_id"] != "b" || !strings.HasSuffix(page.NextCursor, ":1") {
				t.Fatalf("incorrect page %+v", page)
			}
		})
	}
}

func TestTraceListFilterValidation(t *testing.T) {
	low, high, negative, nan, inf := 0.5, 100.0, -1.0, math.NaN(), math.Inf(1)
	for _, bad := range []TraceListOptions{
		{Service: strings.Repeat("a", 129)}, {Operation: strings.Repeat("a", 513)},
		{MinDurationMS: &high, MaxDurationMS: &low}, {MinDurationMS: &negative},
		{MaxDurationMS: &negative}, {MinDurationMS: &nan}, {MaxDurationMS: &inf},
	} {
		if _, _, err := bad.filters(); !errors.Is(err, ErrInvalidQuery) {
			t.Errorf("accepted invalid filters %+v", bad)
		}
	}
}

func TestSearchResponseBudget(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		fmt.Fprintf(w, "{\"_time\":\"2026-10-01T00:00:00Z\",\"_msg\":%q}\n", strings.Repeat("A", maxLogPageBytes))
		fmt.Fprintln(w, `{"_time":"2026-09-30T23:59:59Z","_msg":"older"}`)
	}))
	defer server.Close()
	client, _ := NewClient(server.URL)
	now := time.Date(2026, 10, 1, 1, 0, 0, 0, time.UTC)
	page, err := client.Search(t.Context(), SearchOptions{Options: Options{Start: now.Add(-time.Hour * 2), End: now, Limit: 50}})
	if err != nil || len(page.Entries) != 1 || !page.Truncated || len(page.Entries[0]["_msg"]) > 4100 || page.NextCursor == "" {
		t.Errorf("expected resumable, abbreviated log, got %d rows: %v", len(page.Entries), err)
	}
}

// This opt-in test inserts synthetic rows. Point it at an isolated test instance.
func TestVictoriaLogsObservability(t *testing.T) {
	base := os.Getenv("AIRIM_TEST_VICTORIALOGS_URL")
	if base == "" {
		t.Skip("requires isolated AIRIM_TEST_VICTORIALOGS_URL")
	}
	client, err := NewClient(base)
	if err != nil {
		t.Fatal(err)
	}
	now := time.Now().UTC()
	id := fmt.Sprintf("test-%d", now.UnixNano())
	at := now.Add(-time.Second).Format(time.RFC3339Nano)
	var rows strings.Builder
	for _, row := range []string{
		`"msg":"http","module":"http","call_id":"123","call_from_id":"0","duration_ms":"3.1","http_status":"200","http_path":"/api/message/Send","req":"omit"`,
		`"msg":"rpc","module":"rpc","call_id":"456","call_from_id":"123","duration_ms":"0.023","rpc_method":"message.Send","rsp":"omit"`,
		`"msg":"a 你好","module":"rpc","call_id":"456"`, `"msg":"b 你好","call_id":"456"`, `"msg":"c 你好","call_id":"456"`,
	} {
		fmt.Fprintf(&rows, `{"time":%q,"req_id":%q,"service":"message","instance":"msg1","level":"info",%s}`+"\n", at, id, row)
	}
	before := now.Add(-2 * time.Second)
	for _, sample := range []struct{ suffix, stamp, service, fields string }{
		{"-a", at, "message", `"call_id":"1","call_from_id":"0","rpc_method":"message.Send","status":"ok","duration_ms":"20"`},
		{"-a", before.Format(time.RFC3339Nano), "user", `"call_id":"2","call_from_id":"1","rpc_method":"user.Lookup","error_code":"-1","duration_ms":"0.4"`},
		{"-b", at, "message", `"call_id":"3","call_from_id":"999","status":"ok","duration_ms":"1"`},
		{"-c", before.Format(time.RFC3339Nano), "mq", `"call_id":"4","call_from_id":"0","from_service":"mqctl","rpc_method":"mq.GetNodeStatus","status":"ok","duration_ms":"1"`},
		{"-d", before.Format(time.RFC3339Nano), "mq", `"call_id":"5","call_from_id":"0","from_service":"mqctl","rpc_method":"mq.GetNodeStatus","status":"error","duration_ms":"1"`},
	} {
		fmt.Fprintf(&rows, `{"time":%q,"req_id":%q,"service":%q,"module":"rpc","msg":"rpc",%s}`+"\n",
			sample.stamp, id+sample.suffix, sample.service, sample.fields)
	}
	httpClient := &http.Client{Timeout: 5 * time.Second}
	resp, err := httpClient.Post(base+"/insert/jsonline?_stream_fields=service&_time_field=time&_msg_field=msg", "application/stream+json", strings.NewReader(rows.String()))
	if err != nil {
		t.Fatal(err)
	}
	resp.Body.Close()
	if resp.StatusCode/100 != 2 {
		t.Fatal(resp.Status)
	}
	opts := Options{Start: now.Add(-time.Minute), End: now, Limit: 2}
	ctx, cancel := context.WithTimeout(t.Context(), 10*time.Second)
	defer cancel()
	for {
		all, err := client.ByRequest(ctx, id, Options{Start: opts.Start, End: opts.End, Limit: 5})
		if err != nil {
			t.Fatal(err)
		}
		if len(all.Entries) < 5 {
			time.Sleep(150 * time.Millisecond)
			continue
		}
		p, err := client.TraceEntries(ctx, id, opts)
		if err != nil {
			t.Fatal(err)
		}
		if len(p.Entries) == 2 {
			for _, e := range p.Entries {
				if e["req"] != "" || e["rsp"] != "" || e["duration_ms"] == "" || e["_time"] != at {
					t.Fatalf("bad projection %+v", e)
				}
			}
			break
		}
		if ctx.Err() != nil {
			t.Fatal("trace missing", p)
		}
		time.Sleep(150 * time.Millisecond)
	}
	query := SearchOptions{Options: opts, RequestID: id}
	p, err := client.Search(ctx, query)
	if err != nil || len(p.Entries) != 2 || p.NextCursor == "" || p.Entries[0]["_msg"] != "a 你好" {
		t.Fatalf("first page %+v %v", p, err)
	}
	query.Cursor = p.NextCursor
	p, err = client.Search(ctx, query)
	if err != nil || len(p.Entries) != 1 || p.NextCursor != "" || p.Entries[0]["_msg"] != "c 你好" {
		t.Fatalf("second page %+v %v", p, err)
	}
	query = SearchOptions{Options: opts, RequestID: id, CallID: "456", Keyword: "你好", Service: "message", Instance: "msg1", Level: "info"}
	query.Limit = 10
	p, err = client.Search(ctx, query)
	if err != nil || len(p.Entries) != 3 {
		t.Fatalf("filter %+v %v", p, err)
	}
	query.IncludeAccess = true
	query.Keyword = ""
	p, err = client.Search(ctx, query)
	if err != nil || len(p.Entries) != 4 {
		t.Fatalf("include access %+v %v", p, err)
	}
	// Exercise the initial, unfiltered Logs page on a precise time interval.
	atTime := now.Add(-time.Second)
	p, err = client.Search(ctx, SearchOptions{Options: Options{Start: atTime, End: atTime.Add(time.Nanosecond), Limit: 10}})
	if err != nil || len(p.Entries) != 3 {
		t.Fatalf("default log search %+v %v", p, err)
	}
	query.Keyword = `" or * | limit 1`
	p, err = client.Search(ctx, query)
	if err != nil || len(p.Entries) > 0 {
		t.Fatalf("keyword was not treated as text: %+v %v", p, err)
	}
	list := TraceListOptions{Options: Options{Start: before, End: atTime.Add(time.Nanosecond), Limit: 2}}
	p, err = client.ListTraces(ctx, list)
	if err != nil || len(p.Entries) != 2 || p.NextCursor == "" ||
		p.Entries[0]["req_id"] != id || p.Entries[0]["call_id"] != "123" || p.Entries[0]["spans"] != "2" ||
		p.Entries[0]["last_seen"] != at || p.Entries[0]["req"] != "" || p.Entries[0]["errors"] != "0" ||
		p.Entries[1]["req_id"] != id+"-a" || p.Entries[1]["errors"] != "1" || p.Entries[1]["spans"] != "2" {
		t.Fatalf("grouping or projection %+v %v", p, err)
	}
	list.Cursor = p.NextCursor
	p, err = client.ListTraces(ctx, list)
	if err != nil || len(p.Entries) != 2 || p.NextCursor != "" ||
		p.Entries[0]["req_id"] != id+"-b" || p.Entries[0]["roots"] != "0" || p.Entries[0]["call_id"] != "" ||
		p.Entries[1]["req_id"] != id+"-d" || p.Entries[1]["errors"] != "1" {
		t.Fatalf("pagination, missing root or failed probe %+v %v", p, err)
	}
	list.Cursor, list.IncludeProbes, list.Limit = "", true, 10
	p, err = client.ListTraces(ctx, list)
	if err != nil || len(p.Entries) != 5 || p.Entries[3]["req_id"] != id+"-c" {
		t.Fatalf("include probes %+v %v", p, err)
	}
	yes, no, zero, ms, slow := true, false, 0.0, 3.1, 20.0
	for _, tc := range []struct {
		opts          TraceListOptions
		wantID, match string
	}{
		{TraceListOptions{Service: "user", Operation: "UsEr.LOOk", MinDurationMS: &slow, MaxDurationMS: &slow, HasError: &yes}, id + "-a", "2"},
		{TraceListOptions{Service: "message", Operation: "send", HasError: &yes}, id + "-a", "1"},
		{TraceListOptions{Operation: "/api/MESSAGE", MinDurationMS: &ms, MaxDurationMS: &ms, HasError: &no}, id, "123"},
		{TraceListOptions{Service: "message", MaxDurationMS: &ms}, id, "123"},
		{TraceListOptions{Operation: "message.Send", HasError: &no}, id, "456"},
		{TraceListOptions{MaxDurationMS: &zero}, "", ""},
		{TraceListOptions{Service: "message", Operation: "user.Lookup"}, "", ""},
		{TraceListOptions{Operation: "message.*"}, "", ""},
		{TraceListOptions{Operation: `" or * | limit 1`}, "", ""},
		{TraceListOptions{Service: `user" or *`}, "", ""},
	} {
		tc.opts.Options = list.Options
		got, err := client.ListTraces(ctx, tc.opts)
		if err != nil {
			t.Fatalf("filters %+v: %v", tc.opts, err)
		}
		if tc.wantID == "" && len(got.Entries) == 0 {
			continue
		}
		if len(got.Entries) != 1 || got.Entries[0]["req_id"] != tc.wantID || got.Entries[0]["match_call_id"] != tc.match ||
			got.Entries[0]["spans"] != "2" || got.Entries[0]["roots"] != "1" || got.Entries[0]["match_rsp"] != "" {
			t.Errorf("filters %+v got %+v", tc.opts, got)
		}
	}
	filtered := TraceListOptions{Options: list.Options, HasError: &yes}
	filtered.Limit = 1
	for i, suffix := range []string{"-a", "-d"} {
		got, err := client.ListTraces(ctx, filtered)
		if err != nil || len(got.Entries) != 1 || got.Entries[0]["req_id"] != id+suffix || (got.NextCursor != "") != (i == 0) {
			t.Fatalf("filtered page %d %+v %v", i+1, got, err)
		}
		filtered.Cursor = got.NextCursor
	}
}
