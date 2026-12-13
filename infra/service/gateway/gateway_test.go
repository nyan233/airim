package main

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/pb/options"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/nameserver/client/pb"
)

type limiterFunc func(context.Context, string, string, routeRecord) (time.Duration, error)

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
			Spec: methodSpec{Visibility: options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL, Default: quota{100, 100}},
		}
	}
	c.publish(snapshot)
	return c
}

func TestGatewayForwardsOneRawJSONArgument(t *testing.T) {
	const body = `{"value":18446744073709551614}`
	calls := 0
	g, err := newGateway("media/BeginUpload", httpCatalog("media/BeginUpload"), limiterFunc(permit), func(_ context.Context, req *pb.DiscoverRequest) (*pb.DiscoverResponse, error) {
		if req.Service != "media" {
			t.Fatalf("discover service %q", req.Service)
		}
		return &pb.DiscoverResponse{Nodes: []*pb.Node{{NodeId: "node", Address: "media:5000"}}}, nil
	}, func(_ context.Context, addr, service, method string, data []byte) ([]byte, error) {
		calls++
		if addr != "media:5000" || service != "media" || method != "BeginUpload" || string(data) != body {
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
		{http.MethodGet, "/api/media/BeginUpload", body, http.StatusMethodNotAllowed},
		{http.MethodPost, "/api/database/Raw", body, http.StatusNotFound},
		{http.MethodPost, "/api/media/BeginUpload", `{"value":}`, http.StatusBadRequest},
		{http.MethodPost, "/api/media/BeginUpload", body, http.StatusOK},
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
	}
	if calls != 1 {
		t.Fatalf("upstream called %d times", calls)
	}
}

func TestGatewayPropagatesRequestID(t *testing.T) {
	const requestID = "test-request-id"
	var forwarded rpc.Headers
	g, err := newGateway("media/BeginUpload", httpCatalog("media/BeginUpload"), limiterFunc(permit), func(_ context.Context, _ *pb.DiscoverRequest) (*pb.DiscoverResponse, error) {
		return &pb.DiscoverResponse{Nodes: []*pb.Node{{NodeId: "node", Address: "media:5000"}}}, nil
	}, func(ctx context.Context, _, _, _ string, data []byte) ([]byte, error) {
		forwarded = rpc.HeadersFromContext(ctx)
		return data, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	request := httptest.NewRequest(http.MethodPost, "/api/media/BeginUpload", strings.NewReader(`{"size":5}`))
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
		func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error) {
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
	c := httpCatalog("message/Send", "user/GetMyProfile", "admin/Me", "admin/ListAccounts")
	probes := 0
	identities := make([]string, 0, 5)
	limiter := limiterFunc(func(_ context.Context, _, identity string, _ routeRecord) (time.Duration, error) {
		identities = append(identities, identity)
		return 0, nil
	})
	g, err := newGateway("", c, limiter, func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error) {
		return &pb.DiscoverResponse{Nodes: []*pb.Node{
			{NodeId: "unregistered", Address: "stale"},
			{NodeId: "node", Address: "live"},
		}}, nil
	}, func(_ context.Context, address, service, method string, body []byte) ([]byte, error) {
		if address != "live" {
			t.Fatalf("forwarded to unregistered node %q", address)
		}
		switch service + "/" + method {
		case "user/GetMyProfile":
			probes++
			if strings.Contains(string(body), strings.Repeat("f", 64)) {
				return []byte(`{"status":{"code":10001,"source":"user"}}`), nil
			}
			return []byte(`{"account":"alice","profile":{"id":9007199254740993}}`), nil
		case "admin/Me":
			probes++
			return []byte(`{"account":{"id":9007199254740993},"status":{"code":0}}`), nil
		default:
			return []byte(`{}`), nil
		}
	})
	if err != nil {
		t.Fatal(err)
	}
	g.trustedProxies, err = parseTrustedProxies("10.0.0.0/8")
	if err != nil {
		t.Fatal(err)
	}
	call := func(route, token string) {
		t.Helper()
		body := `{"session_token":"` + token + `","user_id":1234}`
		request := httptest.NewRequest(http.MethodPost, "/api/"+route, strings.NewReader(body))
		header := "IM_SESSION_ID"
		if strings.HasPrefix(route, "admin/") {
			header = "ADMIN_SESSION_ID"
		}
		request.Header.Set(header, token)
		request.RemoteAddr = "10.1.2.3:1234"
		request.Header.Set("X-Forwarded-For", "192.0.2.99, 192.0.2.10, 10.0.1.2")
		response := httptest.NewRecorder()
		g.ServeHTTP(response, request)
		if response.Code != http.StatusOK {
			t.Fatalf("unexpected response for %s: %d %s", route, response.Code, response.Body.String())
		}
	}
	token := strings.Repeat("a", 64)
	call("message/Send", token)
	call("message/Send", token)
	call("message/Send", strings.Repeat("b", 64))
	call("admin/ListAccounts", "adm_"+strings.Repeat("c", 64))
	call("message/Send", strings.Repeat("f", 64))
	want := "user:9007199254740993,user:9007199254740993,user:9007199254740993,admin:9007199254740993,ip:192.0.2.10"
	if got := strings.Join(identities, ","); got != want || probes != 4 {
		t.Fatalf("identities %s, verification calls %d", got, probes)
	}
}
