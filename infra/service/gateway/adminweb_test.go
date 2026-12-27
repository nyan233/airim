package main

import (
	"bytes"
	"context"
	"io"
	"net"
	"net/http"
	"net/http/httptrace"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	dhttp "github.com/nyan233/ddio/http"
	jsoncodec "github.com/nyan233/jjs-go"
)

func TestSessionHeadersAreIsolated(t *testing.T) {
	for _, tc := range []struct{ service, im, admin, want string }{
		{"user", "im", "admin", "im"}, {"admin", "im", "admin", "admin"},
		{"admin", "im", "", ""}, {"message", "", "admin", ""},
	} {
		headers := make(http.Header)
		headers.Set("IM_SESSION_ID", tc.im)
		headers.Set("ADMIN_SESSION_ID", tc.admin)
		cred, err := readCredential(tc.service, "", headers)
		if err != nil {
			t.Fatal(err)
		}
		body, err := sessionBody([]byte(`{"session_token":"body","SESSION_TOKEN":"bypass","sessionToken":"camel","id":9007199254740993}`))
		if err != nil {
			t.Fatal(err)
		}
		var got struct {
			Token string `json:"session_token"`
			ID    int64  `json:"id"`
		}
		if err := jsoncodec.Unmarshal(body, &got); err != nil {
			t.Fatal(err)
		}
		if cred.token != tc.want || got.Token != "" || got.ID != 9007199254740993 {
			t.Fatalf("%s: %s", tc.service, body)
		}
	}
	for _, body := range []string{`null`, `[]`, `42`} {
		if _, err := sessionBody([]byte(body)); err == nil {
			t.Fatalf("accepted %s", body)
		}
	}
	headers := make(http.Header)
	headers.Add("ADMIN_SESSION_ID", "first")
	headers.Add("ADMIN_SESSION_ID", "second")
	if _, err := readCredential("admin", "", headers); err == nil {
		t.Fatal("accepted duplicate credentials")
	}
}

func TestSessionBodyPreservesCleanJSON(t *testing.T) {
	for _, body := range []string{
		`  { "value" : 18446744073709551614, "b": 1.0000 } `,
		`{"nested":{"session_token":"keep"},"label":"a\tb"}`,
	} {
		raw := []byte(body)
		got, err := sessionBody(raw)
		if err != nil || !bytes.Equal(got, raw) || &got[0] != &raw[0] {
			t.Fatalf("clean body was rewritten: %q, %v", got, err)
		}
	}
	for _, body := range []string{
		`{"se\u0073sion_token":"bad","SESSION\u0054OKEN":"bad","id":1}`,
		`{"ſeSSion_toKen":"bad","sessionToken":"bad","sessionToken":"bad","id":1}`,
	} {
		got, err := sessionBody([]byte(body))
		if err != nil || string(got) != `{"id":1}` {
			t.Fatalf("token was not stripped: %q, %v", got, err)
		}
	}
}

func TestGatewayHTTP11(t *testing.T) {
	g, err := newGateway("", httpCatalog("user/GetProfile"), limiterFunc(permit), func(context.Context, string) ([]rpc.Node, error) {
		return []rpc.Node{{ID: "node", Address: "upstream"}}, nil
	}, func(_ context.Context, _, _, _ string, data []byte) ([]byte, error) { return data, nil })
	if err != nil {
		t.Fatal(err)
	}
	srv, err := listenHTTP("127.0.0.1:0", g.handle)
	if err != nil {
		t.Fatal(err)
	}
	defer srv.Close()
	tr := &http.Transport{MaxConnsPerHost: 1}
	defer tr.CloseIdleConnections()
	client := &http.Client{Transport: tr, Timeout: 5 * time.Second}
	url := "http://" + srv.Addrs()[0].String() + "/api/user/GetProfile"
	const body = `{ "id" : 18446744073709551614 }`
	for i, tc := range []struct {
		raw    string
		status int
	}{
		{body, 200}, {`{"sessionToken":"x"}`, 200}, {"[]", 400}, {body, 400},
		{strings.Repeat("x", maxRequestBody+1), 413},
	} {
		var reused bool
		ctx := httptrace.WithClientTrace(t.Context(), &httptrace.ClientTrace{GotConn: func(info httptrace.GotConnInfo) { reused = info.Reused }})
		req, err := http.NewRequestWithContext(ctx, "POST", url, strings.NewReader(tc.raw))
		if err != nil {
			t.Fatal(err)
		}
		req.Header.Set("X-Request-ID", "request-0001")
		if i == 1 {
			req.ContentLength = -1
		}
		if i == 3 {
			req.Header.Add("IM_SESSION_ID", "a")
			req.Header.Add("IM_SESSION_ID", "b")
		}
		rsp, err := client.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		got, err := io.ReadAll(rsp.Body)
		rsp.Body.Close()
		if err != nil || rsp.StatusCode != tc.status || rsp.Proto != "HTTP/1.1" || (i > 0 && !reused) || rsp.Header.Get("X-Request-ID") != "request-0001" || rsp.Header.Get("Cache-Control") != "no-store" {
			t.Fatalf("case %d: %s, %s, reused=%v, headers=%v, err=%v", i, rsp.Status, rsp.Proto, reused, rsp.Header, err)
		}
		if (i == 0 && string(got) != body) || (i == 1 && string(got) != "{}") {
			t.Fatalf("body %q", got)
		}
	}
}

func TestGatewayHTTPShutdown(t *testing.T) {
	started, release := make(chan struct{}), make(chan struct{})
	h := &drainingHandler{handler: func(c *dhttp.Ctx) {
		close(started)
		<-release
		_ = c.Reply(200, "", nil)
	}}
	srv, err := listenHTTP("127.0.0.1:0", h.handle)
	if err != nil {
		t.Fatal(err)
	}
	defer srv.Close()
	client := &http.Client{Transport: &http.Transport{}, Timeout: 5 * time.Second}
	defer client.CloseIdleConnections()
	url := "http://" + srv.Addrs()[0].String() + "/"
	request := func() int {
		rsp, err := client.Get(url)
		if err != nil {
			t.Error(err)
			return 0
		}
		rsp.Body.Close()
		return rsp.StatusCode
	}
	result := make(chan int, 1)
	go func() { result <- request() }()
	select {
	case <-started:
	case <-time.After(5 * time.Second):
		close(release)
		t.Fatal("request did not reach handler")
	}
	done := make(chan struct{})
	go func() { h.drain(); close(done) }()
	for {
		h.mu.Lock()
		draining := h.drained != nil
		h.mu.Unlock()
		if draining {
			break
		}
		time.Sleep(time.Millisecond)
	}
	if request() != 503 {
		t.Error("accepted a new request during drain")
	}
	select {
	case <-done:
		t.Error("failed to wait for active request")
	default:
	}
	close(release)
	if code := <-result; code != 200 {
		t.Errorf("in-flight request returned %d", code)
	}
	select {
	case <-done:
	case <-time.After(time.Second):
		t.Fatal("drain did not complete")
	}
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer ln.Close()
	if err := serveHTTP(t.Context(), ln.Addr().String(), h.handle); err == nil {
		t.Error("ignored listen error")
	}
}

func TestGatewayHTTPMetrics(t *testing.T) {
	ctx := metrics.WithRegistry(t.Context())
	g := &gateway{}
	g.registerMetrics(ctx)
	g.metrics.observe("bench/Echo", 200, time.Millisecond)
	srv, err := listenHTTP("127.0.0.1:0", g.monitoredHandler(ctx))
	if err != nil {
		t.Fatal(err)
	}
	defer srv.Close()
	client := &http.Client{Transport: &http.Transport{MaxConnsPerHost: 1}, Timeout: 5 * time.Second}
	defer client.CloseIdleConnections()
	for _, method := range []string{"GET", "HEAD", "POST"} {
		req, err := http.NewRequestWithContext(ctx, method, "http://"+srv.Addrs()[0].String()+"/metrics?q=1", nil)
		if err != nil {
			t.Fatal(err)
		}
		rsp, err := client.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		body, err := io.ReadAll(rsp.Body)
		rsp.Body.Close()
		if err != nil {
			t.Fatal(err)
		}
		if method == "POST" {
			if rsp.StatusCode != http.StatusNotFound {
				t.Fatalf("POST exposed metrics with status %d", rsp.StatusCode)
			}
			continue
		}
		if rsp.StatusCode != 200 || rsp.Header.Get("Content-Type") != metrics.ContentType ||
			(method == "GET" && !bytes.Contains(body, []byte("airim_gateway_requests_total"))) ||
			(method == "HEAD" && (len(body) != 0 || rsp.ContentLength <= 0)) {
			t.Fatalf("%s /metrics: %d, length %d, %v", method, rsp.StatusCode, len(body), rsp.Header)
		}
	}
}

func TestGatewayHTTPDisconnectCancelsRPC(t *testing.T) {
	started, canceled := make(chan struct{}), make(chan struct{})
	g, err := newGateway("", httpCatalog("user/GetProfile"), limiterFunc(permit), func(context.Context, string) ([]rpc.Node, error) {
		return []rpc.Node{{ID: "node", Address: "upstream"}}, nil
	}, func(ctx context.Context, _, _, _ string, body []byte) ([]byte, error) {
		close(started)
		<-ctx.Done()
		if ctx.Err() == context.Canceled && string(body) == "{}" {
			close(canceled)
		}
		return nil, ctx.Err()
	})
	if err != nil {
		t.Fatal(err)
	}
	srv, err := listenHTTP("127.0.0.1:0", g.handle)
	if err != nil {
		t.Fatal(err)
	}
	defer srv.Close()
	conn, err := net.DialTimeout("tcp", srv.Addrs()[0].String(), 3*time.Second)
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()
	if _, err := io.WriteString(conn, "POST /api/user/GetProfile HTTP/1.1\r\nHost: test\r\nContent-Length: 2\r\n\r\n{}"); err != nil {
		t.Fatal(err)
	}
	select {
	case <-started:
	case <-time.After(3 * time.Second):
		t.Fatal("request did not reach RPC")
	}
	conn.Close()
	select {
	case <-canceled:
	case <-time.After(3 * time.Second):
		t.Fatal("RPC did not see client cancellation with the original body")
	}
}
