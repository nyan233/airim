package main

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/logging"
	"github.com/nyan233/airim/infra/pb/options"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/session"
	jjs "github.com/nyan233/jjs-go"
)

type limiterFunc func(context.Context, string, string, routeRecord) (time.Duration, error)

// Route unit tests use httptest requests. The listener tests exercise the
// native ddio framing, borrowed buffers and actual network responses.
func (g *gateway) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	body, err := io.ReadAll(r.Body)
	if err != nil {
		panic(err)
	}
	var out gatewayResponse
	g.route(&out, r, body)
	for k, values := range out.header {
		w.Header()[k] = values
	}
	w.WriteHeader(out.status)
	if r.Method != http.MethodHead {
		_, _ = w.Write(out.body)
	}
}

func (f limiterFunc) take(ctx context.Context, route, subject string, record routeRecord) (time.Duration, error) {
	return f(ctx, route, subject, record)
}

func permit(context.Context, string, string, routeRecord) (time.Duration, error) { return 0, nil }

func httpCatalog(routes ...string) *catalog {
	c := &catalog{}
	now := time.Now()
	snapshot := &catalogSnapshot{
		readAt:      now,
		catalogData: catalogData{Nodes: make(map[string]map[string]serviceNode), Routes: make(map[string]routeRecord)},
	}
	for _, route := range routes {
		service, _, _ := strings.Cut(route, "/")
		snapshot.Nodes[service] = map[string]serviceNode{"node": {ExpiresAt: now.Add(nodeLease).UnixMilli()}}
		snapshot.Routes[route] = routeRecord{
			Kind: options.ServiceKind_SERVICE_KIND_BIZ, Active: true, Version: 1,
			Spec: methodSpec{AllowAnonymous: route == "user/GetProfile", Visibility: options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL, Default: quota{100, 100}},
		}
	}
	c.publish(snapshot)
	return c
}

func TestGatewayForwardsOneRawJSONArgument(t *testing.T) {
	const body = `{"value":18446744073709551614}`
	calls := 0
	g, err := newGateway("user/GetProfile", httpCatalog("user/GetProfile"), limiterFunc(permit), func(_ context.Context, req string) ([]rpc.Node, error) {
		if req != "user" {
			t.Fatalf("discover service %q", req)
		}
		return []rpc.Node{{ID: "node", Address: "user:5000"}}, nil
	}, func(_ context.Context, addr, service, method string, data []byte) ([]byte, error) {
		calls++
		if addr != "user:5000" || service != "user" || method != "GetProfile" || string(data) != body {
			t.Fatalf("proxy: %q %q %q %s", addr, service, method, data)
		}
		return data, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	cases := []struct {
		method string
		path   string
		body   string
		status int
	}{
		{http.MethodGet, "/api/user/GetProfile", body, http.StatusMethodNotAllowed},
		{http.MethodPost, "/api/database/Raw", body, http.StatusNotFound},
		{http.MethodPost, "/api/user/GetProfile", `{"value":}`, http.StatusBadRequest},
		{http.MethodPost, "/api/user/GetProfile", body, http.StatusOK},
	}
	for _, tc := range cases {
		response := httptest.NewRecorder()
		g.ServeHTTP(response, httptest.NewRequest(tc.method, tc.path, strings.NewReader(tc.body)))
		if response.Code != tc.status || (tc.status == http.StatusOK && response.Body.String() != body) {
			t.Fatalf("%s %s: got %d %s, want %d", tc.method, tc.path, response.Code, response.Body, tc.status)
		}
		if response.Header().Get("Content-Type") != "application/json" {
			t.Fatalf("response content-type: %q", response.Header().Get("Content-Type"))
		}
		if response.Header().Get("Cache-Control") != "no-store" {
			t.Fatal("RPC response may be cached")
		}
	}
	if calls != 1 {
		t.Fatalf("upstream called %d times", calls)
	}
}

func TestAnonymousAccessNeverTrustsRequestIdentity(t *testing.T) {
	const missing = "11111111-1111-4111-8111-444444444444"
	const down = "11111111-1111-4111-8111-555555555555"
	var calls, lookups int
	g, err := newGateway("", httpCatalog("user/GetProfile"), limiterFunc(func(_ context.Context, _, subject string, _ routeRecord) (time.Duration, error) {
		if subject != "ip:192.0.2.1" {
			t.Fatalf("invalid anonymous subject %q", subject)
		}
		return 0, nil
	}), func(context.Context, string) ([]rpc.Node, error) {
		return []rpc.Node{{ID: "node", Address: "live"}}, nil
	}, func(ctx context.Context, _, _, _ string, body []byte) ([]byte, error) {
		calls++
		if _, ok := rpc.IdentityFromContext(ctx); ok || strings.Contains(string(body), "forged") {
			t.Error("client identity escaped into RPC")
		}
		return []byte("{}"), nil
	})
	if err != nil {
		t.Fatal(err)
	}
	g.getSession = func(_ context.Context, id string) (*session.Session, error) {
		lookups++
		if id == missing {
			return nil, session.ErrNotFound
		}
		if id == down {
			return nil, errors.New("valkey unavailable")
		}
		t.Fatal("invalid session ID sent to Valkey")
		return nil, nil
	}
	for _, tc := range []struct {
		tokens          []string
		status, lookups int
	}{
		{nil, 200, 0}, {[]string{"malformed"}, 200, 0}, {[]string{missing}, 200, 1},
		{[]string{down}, 503, 1}, {[]string{missing, missing}, 400, 0},
	} {
		calls, lookups = 0, 0
		req := httptest.NewRequest("POST", "/api/user/GetProfile", strings.NewReader(`{"session_token":"forged","sessionToken":"forged"}`))
		for _, token := range tc.tokens {
			req.Header.Add("IM_SESSION_ID", token)
		}
		req.Header.Set("airim-identity", "forged")
		w := httptest.NewRecorder()
		g.ServeHTTP(w, req)
		if w.Code != tc.status || lookups != tc.lookups || (calls == 1) != (tc.status == 200) {
			t.Fatalf("status %d (want %d), calls %d, lookups %d", w.Code, tc.status, calls, lookups)
		}
	}
}

func TestGatewayPropagatesRequestID(t *testing.T) {
	const requestID = "test-request-id"
	var forwarded rpc.Headers
	g, err := newGateway("user/GetProfile", httpCatalog("user/GetProfile"), limiterFunc(permit), func(_ context.Context, _ string) ([]rpc.Node, error) {
		return []rpc.Node{{ID: "node", Address: "user:5000"}}, nil
	}, func(ctx context.Context, _, _, _ string, data []byte) ([]byte, error) {
		forwarded = rpc.HeadersFromContext(ctx)
		return data, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	request := httptest.NewRequest(http.MethodPost, "/api/user/GetProfile", strings.NewReader(`{"size":5}`))
	request.Header.Set("X-Request-ID", requestID)
	response := httptest.NewRecorder()
	g.ServeHTTP(response, request)
	if response.Code != http.StatusOK {
		t.Fatalf("status = %d, body = %s", response.Code, response.Body)
	}
	if response.Header().Get("X-Request-ID") != requestID {
		t.Fatalf("missing response request ID")
	}
	if forwarded.FromService != "gateway" || forwarded.ReqID != requestID || forwarded.CallID == 0 || forwarded.CallFromID != 0 {
		t.Fatalf("forwarded headers = %+v", forwarded)
	}
}

func TestGatewayTraceIncludesBusinessStatus(t *testing.T) {
	var buf bytes.Buffer
	old := slog.Default()
	slog.SetDefault(logging.New(&buf, slog.LevelInfo))
	t.Cleanup(func() { slog.SetDefault(old) })
	const body = `{"status":{"source":"user","code":10005,"message":"private-response"}}`
	g, err := newGateway("user/GetProfile", httpCatalog("user/GetProfile"), limiterFunc(permit), func(context.Context, string) ([]rpc.Node, error) {
		return []rpc.Node{{ID: "node", Address: "user:5000"}}, nil
	}, func(context.Context, string, string, string, []byte) ([]byte, error) { return []byte(body), nil })
	if err != nil {
		t.Fatal(err)
	}
	resp := httptest.NewRecorder()
	g.ServeHTTP(resp, httptest.NewRequest(http.MethodPost, "/api/user/GetProfile", strings.NewReader("{}")))
	var record struct {
		ReqID  string `json:"req_id"`
		Source string `json:"error_source"`
		Code   int    `json:"error_code"`
		Start  string `json:"start_time"`
	}
	if err := jjs.Unmarshal(buf.Bytes(), &record); err != nil {
		t.Fatal(err)
	}
	if resp.Code != 200 || resp.Body.String() != body || record.ReqID != resp.Header().Get("X-Request-ID") ||
		record.Code != 10005 || record.Source != "user" || strings.Contains(buf.String(), "private-response") {
		t.Fatalf("unexpected gateway trace: %s", buf.String())
	}
	if _, err := time.Parse(time.RFC3339Nano, record.Start); err != nil {
		t.Fatal(err)
	}
}

func TestGatewayMetadataGatesHTTPAndRepliesWithLimitStatus(t *testing.T) {
	c := httpCatalog("admin/Me", "admin/Internal", "storage/ApplyUpload", "user/GetProfile")
	snapshot := c.current.Load()
	record := snapshot.Routes["admin/Internal"]
	record.Spec.Visibility = options.MethodVisibility_METHOD_VISIBILITY_INTERNAL
	snapshot.Routes["admin/Internal"] = record
	record = snapshot.Routes["storage/ApplyUpload"]
	record.Kind = options.ServiceKind_SERVICE_KIND_INFRA
	snapshot.Routes["storage/ApplyUpload"] = record
	mode := http.StatusTooManyRequests
	limiter := limiterFunc(func(_ context.Context, route, identity string, _ routeRecord) (time.Duration, error) {
		if route != "admin/Me" || identity != "ip:192.0.2.10" {
			t.Fatalf("unexpected limited route or identity: %q %q", route, identity)
		}
		if mode == http.StatusServiceUnavailable {
			return 0, errors.New("Valkey failed")
		}
		return 1100 * time.Millisecond, nil
	})
	g, err := newGateway("admin/Me,admin/Internal,storage/ApplyUpload", c, limiter,
		func(context.Context, string) ([]rpc.Node, error) {
			t.Fatal("unexpected discovery")
			return nil, nil
		}, nil)
	if err != nil {
		t.Fatal(err)
	}
	perform := func(route string) *httptest.ResponseRecorder {
		t.Helper()
		request := httptest.NewRequest(http.MethodPost, "/api/"+route, strings.NewReader(`{}`))
		request.RemoteAddr = "192.0.2.10:4321"
		request.Header.Set("X-Forwarded-For", "192.0.2.20")
		response := httptest.NewRecorder()
		g.ServeHTTP(response, request)
		return response
	}
	for _, route := range []string{"admin/Internal", "storage/ApplyUpload", "gateway/UpdateRateLimit", "user/GetProfile"} {
		if response := perform(route); response.Code != http.StatusNotFound {
			t.Fatalf("unauthorized route %q: %d", route, response.Code)
		}
	}
	if response := perform("admin/Me"); response.Code != mode ||
		response.Header().Get("Retry-After") != "2" || response.Header().Get("X-Request-ID") == "" ||
		!strings.Contains(response.Body.String(), `"source":"gateway"`) ||
		!strings.Contains(response.Body.String(), `"code":10004`) {
		t.Fatalf("invalid HTTP limit response: %d %v %s", response.Code, response.Header(), response.Body.String())
	}
	mode = http.StatusServiceUnavailable
	if response := perform("admin/Me"); response.Code != mode ||
		!strings.Contains(response.Body.String(), `"code":10005`) {
		t.Fatalf("limiter failure was not closed: %d %s", response.Code, response.Body.String())
	}
}

func TestGatewayVerifiedIdentityAndTrustedProxy(t *testing.T) {
	const first = "11111111-1111-4111-8111-111111111111"
	const other = "11111111-1111-4111-8111-222222222222"
	const admin = "11111111-1111-4111-8111-333333333333"
	const missing = "11111111-1111-4111-8111-444444444444"
	const down = "11111111-1111-4111-8111-555555555555"
	var subject, forwarded string
	var actor rpc.Identity
	c := httpCatalog("message/Send", "admin/ListAccounts")
	g, err := newGateway("", c, limiterFunc(func(_ context.Context, _, s string, _ routeRecord) (time.Duration, error) {
		subject = s
		return 0, nil
	}), func(_ context.Context, r string) ([]rpc.Node, error) {
		if r != "message" && r != "admin" {
			t.Fatalf("unexpected discovery %q", r)
		}
		return []rpc.Node{{ID: "unregistered", Address: "stale"}, {ID: "node", Address: "live"}}, nil
	}, func(ctx context.Context, address, svc, method string, body []byte) ([]byte, error) {
		if address != "live" || (svc+"/"+method != "message/Send" && svc+"/"+method != "admin/ListAccounts") {
			t.Fatalf("unexpected identity probe %s/%s at %s", svc, method, address)
		}
		actor, _ = rpc.IdentityFromContext(ctx)
		forwarded = string(body)
		return []byte("{}"), nil
	})
	if err != nil {
		t.Fatal(err)
	}
	g.trustedProxies, err = parseTrustedProxies("10.0.0.0/8")
	if err != nil {
		t.Fatal(err)
	}
	g.getSession = func(_ context.Context, id string) (*session.Session, error) {
		switch id {
		case first, other:
			return &session.Session{Type: "user", Key: "10001", Role: "user", DeviceId: "device1", RbacKey: "im:9007199254740993"}, nil
		case admin:
			return &session.Session{Type: "admin", Key: "10001", RbacKey: "admin:9007199254740993"}, nil
		case missing:
			return nil, session.ErrNotFound
		case down:
			return nil, errors.New("store unavailable")
		default:
			t.Fatal("unexpected session lookup")
			return nil, nil
		}
	}
	for _, tc := range []struct {
		token, want string
		status      int
	}{
		{first, "im:9007199254740993", 200}, {other, "im:9007199254740993", 200},
		{"adm_" + admin, "admin:9007199254740993", 200},
		{admin, "ip:192.0.2.10", 401}, {"adm_" + first, "ip:192.0.2.10", 401},
		{missing, "ip:192.0.2.10", 401}, {"malformed", "ip:192.0.2.10", 401}, {"", "ip:192.0.2.10", 401}, {down, "", 503},
	} {
		route, header := "message/Send", "IM_SESSION_ID"
		if strings.HasPrefix(tc.token, "adm_") {
			route, header = "admin/ListAccounts", "ADMIN_SESSION_ID"
		}
		request := httptest.NewRequest("POST", "/api/"+route, strings.NewReader(`{"session_token":"fake","user_id":1234}`))
		request.Header.Set(header, tc.token)
		request.Header.Set("airim-identity", "untrusted")
		request.Header.Set("rbac_key", "forged")
		request.RemoteAddr = "10.1.2.3:1234"
		request.Header.Set("X-Forwarded-For", "192.0.2.99, 192.0.2.10, 10.0.1.2")
		w := httptest.NewRecorder()
		subject, forwarded = "", ""
		g.ServeHTTP(w, request)
		if w.Code != tc.status || subject != tc.want || strings.Contains(forwarded, "fake") {
			t.Fatalf("status=%d subject=%s", w.Code, subject)
		}
		if tc.status == 503 {
			if forwarded != "" || !strings.Contains(w.Body.String(), "rate limit identity unavailable") {
				t.Fatal("failed open")
			}
		} else if strings.HasPrefix(tc.want, "ip:") {
			if forwarded != "" || !strings.Contains(w.Body.String(), `"code":10007`) {
				t.Fatal("unverified credential forwarded")
			}
		} else {
			if forwarded == "" || strings.Contains(forwarded, tc.token) || strings.Contains(forwarded, "session_token") || actor.Key != "10001" || actor.RBACKey != tc.want {
				t.Fatal("incorrect authenticated principal or bearer token forwarded")
			}
			if header == "IM_SESSION_ID" && (actor.Type != "user" || actor.Role != "user" || actor.DeviceID != "device1" || actor.SessionHash != "") {
				t.Fatal("wrong user identity or credential digest disclosed")
			}
			if header == "ADMIN_SESSION_ID" && (actor.Type != "admin" || len(actor.SessionHash) != 64) {
				t.Fatal("incorrect admin metadata")
			}
		}
	}
}

// Hold more distinct lookups than the former process-wide probe limit.
func TestConcurrentSessionSubjects(t *testing.T) {
	const n = 64
	entered := make(chan struct{}, n)
	release := make(chan struct{})
	g := &gateway{getSession: func(ctx context.Context, id string) (*session.Session, error) {
		entered <- struct{}{}
		select {
		case <-release:
		case <-ctx.Done():
			return nil, ctx.Err()
		}
		return &session.Session{Type: "user", Key: id, RbacKey: "im:" + id}, nil
	}}
	var wg sync.WaitGroup
	for i := range n {
		wg.Add(1)
		go func() {
			defer wg.Done()
			id := fmt.Sprintf("11111111-1111-4111-8111-%012d", i)
			got, verified, err := g.subject(t.Context(), httptest.NewRequest("POST", "/", nil), credential{kind: "user", token: id})
			if err != nil || verified == nil || got != "im:"+id {
				t.Errorf("subject failed: %v", err)
			}
		}()
	}
	deadline := time.After(750 * time.Millisecond)
	defer func() { close(release); wg.Wait() }()
	for range n {
		select {
		case <-entered:
		case <-deadline:
			t.Fatal("session lookup blocked")
		}
	}
}
