// Package logquery queries VictoriaLogs for the administration backend.
package logquery

import (
	"bufio"
	"context"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"regexp"
	"strconv"
	"strings"
	"time"

	jjs "github.com/nyan233/jjs-go"
)

const (
	defaultLimit = 500
	maxLimit     = 2000
	maxLineBytes = 1 << 20
	maxBodyBytes = 32 << 20
)

var requestIDPattern = regexp.MustCompile(`^[A-Za-z0-9._-]{1,128}$`)

type Client struct {
	queryURL *url.URL
	http     *http.Client
}

// NewClient takes a server-configured VictoriaLogs base URL.
func NewClient(baseURL string) (*Client, error) {
	base, err := url.Parse(baseURL)
	if err != nil || base.Hostname() == "" || (base.Scheme != "http" && base.Scheme != "https") ||
		base.User != nil || base.Fragment != "" || base.RawQuery != "" || base.ForceQuery {
		return nil, errors.New("VictoriaLogs base URL must be an HTTP or HTTPS URL")
	}
	return &Client{
		queryURL: base.JoinPath("select", "logsql", "query"),
		http:     &http.Client{Timeout: 10 * time.Second},
	}, nil
}

type Options struct {
	Start time.Time // Inclusive. Defaults to 24 hours before End.
	End   time.Time // Exclusive. Defaults to the current time.
	Limit int       // Defaults to 500. Maximum is 2000.
}

// Entry holds the flattened string fields returned by VictoriaLogs.
type Entry map[string]string

type Page struct {
	Entries   []Entry `json:"entries"`
	Truncated bool    `json:"truncated"`
}

// Call is one node in the request's call graph. EntryIndexes reference Page.Entries.
// IDs are decimal strings so JSON consumers retain all 64 bits.
type Call struct {
	ID            string `json:"call_id"`
	ParentID      string `json:"call_from_id"`
	Service       string `json:"service"`
	ParentMissing bool   `json:"parent_missing,omitempty"`
	EntryIndexes  []int  `json:"entry_indexes"`
}

type Trace struct {
	Page
	Calls []Call `json:"calls"`
}

// ByRequest finds logs with the exact req_id and groups them by call ID.
func (c *Client) ByRequest(ctx context.Context, reqID string, opts Options) (Trace, error) {
	query, err := requestFilter(reqID)
	if err != nil {
		return Trace{}, err
	}
	page, err := c.query(ctx, query, opts)
	if err != nil {
		return Trace{}, err
	}
	return Trace{Page: page, Calls: groupCalls(page.Entries)}, nil
}

// Children finds the log lines for direct child calls within the same request.
func (c *Client) Children(ctx context.Context, reqID, callID string, opts Options) (Page, error) {
	query, err := requestFilter(reqID)
	if err != nil {
		return Page{}, err
	}
	if !ValidCallID(callID) {
		return Page{}, errors.New("call ID must be a nonzero decimal uint64")
	}
	return c.query(ctx, query+` call_from_id:="`+callID+`"`, opts)
}

func requestFilter(reqID string) (string, error) {
	if !requestIDPattern.MatchString(reqID) {
		return "", errors.New("invalid request ID")
	}
	return `req_id:="` + reqID + `"`, nil
}

func ValidCallID(value string) bool {
	id, err := strconv.ParseUint(value, 10, 64)
	return err == nil && id != 0 && strconv.FormatUint(id, 10) == value
}

func groupCalls(entries []Entry) []Call {
	calls := make([]Call, 0)
	byID := make(map[string]int)
	for index, entry := range entries {
		id := entry["call_id"]
		if !ValidCallID(id) {
			continue
		}
		at, ok := byID[id]
		if !ok {
			at = len(calls)
			byID[id] = at
			calls = append(calls, Call{
				ID: id, ParentID: entry["call_from_id"], Service: entry["service"],
			})
		}
		calls[at].EntryIndexes = append(calls[at].EntryIndexes, index)
	}
	for i := range calls {
		parent := calls[i].ParentID
		if parent != "" && parent != "0" {
			_, present := byID[parent]
			calls[i].ParentMissing = !present
		}
	}
	return calls
}

func (c *Client) query(ctx context.Context, filter string, opts Options) (Page, error) {
	if opts.End.IsZero() {
		opts.End = time.Now()
	}
	if opts.Start.IsZero() {
		opts.Start = opts.End.Add(-24 * time.Hour)
	}
	if !opts.Start.Before(opts.End) {
		return Page{}, errors.New("query start must precede end")
	}
	if opts.Limit == 0 {
		opts.Limit = defaultLimit
	}
	if opts.Limit < 1 || opts.Limit > maxLimit {
		return Page{}, fmt.Errorf("query limit must be between 1 and %d", maxLimit)
	}
	// Fetch one extra row to tell the caller whether part of a trace was omitted.
	query := fmt.Sprintf("%s | sort by (_time) limit %d", filter, opts.Limit+1)
	return c.execute(ctx, query, opts)
}

func (c *Client) execute(ctx context.Context, query string, opts Options) (Page, error) {
	data := url.Values{
		"query": {query},
		"start": {opts.Start.UTC().Format(time.RFC3339Nano)},
		"end":   {opts.End.UTC().Format(time.RFC3339Nano)},
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.queryURL.String(), strings.NewReader(data.Encode()))
	if err != nil {
		return Page{}, err
	}
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	resp, err := c.http.Do(req)
	if err != nil {
		return Page{}, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return Page{}, fmt.Errorf("VictoriaLogs query returned HTTP %d", resp.StatusCode)
	}
	body := &io.LimitedReader{R: resp.Body, N: maxBodyBytes + 1}
	scanner := bufio.NewScanner(body)
	scanner.Buffer(make([]byte, 32<<10), maxLineBytes)
	page := Page{Entries: make([]Entry, 0, min(opts.Limit, 64))}
	for scanner.Scan() {
		if len(page.Entries) == opts.Limit {
			page.Truncated = true
			break
		}
		var entry Entry
		if err := jjs.Unmarshal(scanner.Bytes(), &entry); err != nil {
			return Page{}, fmt.Errorf("decode VictoriaLogs log entry: %w", err)
		}
		page.Entries = append(page.Entries, entry)
	}
	if body.N == 0 {
		return Page{}, errors.New("VictoriaLogs query exceeded the response size limit")
	}
	if err := scanner.Err(); err != nil {
		return Page{}, fmt.Errorf("read VictoriaLogs response: %w", err)
	}
	return page, nil
}
