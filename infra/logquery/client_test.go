package logquery

import (
	"context"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestByRequestRetainsFullIDsAndMissingParents(t *testing.T) {
	wantFilter := `req_id:="req-123" | sort by (_time) limit 5`
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost || r.URL.Path != "/select/logsql/query" || r.FormValue("query") != wantFilter {
			t.Error("unexpected query request")
		}
		if r.FormValue("start") == "" || r.FormValue("end") == "" {
			t.Error("missing query time bounds")
		}
		fmt.Fprintln(w, `{"call_id":"3","call_from_id":"18446744073709551615","service":"user"}`)
		fmt.Fprintln(w, `{"call_id":"3","call_from_id":"18446744073709551615","service":"user","_msg":"same call"}`)
		fmt.Fprintln(w, `{"call_id":"18446744073709551615","call_from_id":"0","service":"gateway"}`)
		fmt.Fprintln(w, `{"call_id":"4","call_from_id":"5","service":"database"}`)
		fmt.Fprintln(w, `{"call_id":"5","call_from_id":"3","service":"user"}`)
	}))
	defer server.Close()
	client, err := NewClient(server.URL)
	if err != nil {
		t.Fatal(err)
	}
	trace, err := client.ByRequest(context.Background(), "req-123", Options{Limit: 4})
	if err != nil {
		t.Fatal(err)
	}
	if !trace.Truncated || len(trace.Entries) != 4 || len(trace.Calls) != 3 {
		t.Fatalf("unexpected trace: %+v", trace)
	}
	if trace.Calls[0].ParentID != "18446744073709551615" || trace.Calls[0].ParentMissing || len(trace.Calls[0].EntryIndexes) != 2 {
		t.Fatalf("unexpected child call: %+v", trace.Calls[0])
	}
	if trace.Calls[1].ParentID != "0" || trace.Calls[1].ParentMissing || !trace.Calls[2].ParentMissing {
		t.Fatalf("unexpected parent status: %+v", trace.Calls)
	}
}

func TestChildrenQueryIsConstrainedToRequest(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if !strings.HasPrefix(r.FormValue("query"), `req_id:="req-123" call_from_id:="18446744073709551615" |`) {
			t.Error("query did not match the request and parent")
		}
		fmt.Fprintln(w, `{"call_id":"3","call_from_id":"18446744073709551615","service":"user"}`)
	}))
	defer server.Close()
	client, err := NewClient(server.URL)
	if err != nil {
		t.Fatal(err)
	}
	page, err := client.Children(context.Background(), "req-123", "18446744073709551615", Options{})
	if err != nil || len(page.Entries) != 1 || page.Truncated {
		t.Fatalf("children: %+v, %v", page, err)
	}
	for _, invalid := range []string{"0", "-1", "18446744073709551616", `" or *`} {
		if _, err := client.Children(context.Background(), "req-123", invalid, Options{}); err == nil {
			t.Fatalf("accepted invalid parent ID %q", invalid)
		}
	}
	if _, err := client.ByRequest(context.Background(), `bad" or *`, Options{}); err == nil {
		t.Fatal("accepted an invalid request ID")
	}
}
