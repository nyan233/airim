package main

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/pb/options"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rawhttp"
	"github.com/nyan233/airim/infra/session"
	"google.golang.org/protobuf/proto"
)

func rawTestGateway(t *testing.T, route string) *gateway {
	t.Helper()
	c := httpCatalog(route)
	snapshot := c.cached(time.Now())
	record := snapshot.Routes[route]
	record.Spec.RawHTTP = true
	record.Spec.AllowAnonymous = route != monitorRoute
	snapshot.Routes[route] = record
	g, err := newGateway("", c, limiterFunc(permit), func(context.Context, string) ([]rpc.Node, error) {
		return []rpc.Node{{ID: "node", Address: "upstream"}}, nil
	}, nil)
	if err != nil {
		t.Fatal(err)
	}
	return g
}

func TestRawHTTPBinding(t *testing.T) {
	g := rawTestGateway(t, "orders/Notify")
	b := &httpBinding{Host: "hooks.test", Method: "POST", Path: "/hooks/event", Route: "orders/Notify", RequestHeaders: []string{"X-Signature"}, ResponseHeaders: []string{"Set-Cookie"}}
	g.bindings[b.Path] = b
	data := []byte{0, 255, 32, 13, 10}
	var calls atomic.Int32
	g.callRaw = func(_ context.Context, _, svc, method string, in, out proto.Message) error {
		calls.Add(1)
		a := in.(*rawhttp.RawReq)
		if svc != "orders" || method != "Notify" || a.Host != b.Host || a.RequestUri != "/hooks/event?id=1&id=2" ||
			a.ContentType != "application/octet-stream" || !bytes.Equal(a.Body, data) ||
			len(a.Headers) != 2 || a.Headers[0].Value != "one" || a.Headers[1].Value != "two" {
			return fmt.Errorf("lost raw HTTP metadata")
		}
		r := out.(*rawhttp.RawRsp)
		r.HttpCode = 201
		r.Body = []byte("<ack/>")
		r.ContentType = "application/xml"
		r.Headers = []*rawhttp.RawHeader{{Name: "Set-Cookie", Value: "a=1"}, {Name: "Set-Cookie", Value: "b=2"}}
		return nil
	}
	srv, err := listenHTTP("127.0.0.1:0", g.handle)
	if err != nil {
		t.Fatal(err)
	}
	defer srv.Close()
	client := &http.Client{Transport: &http.Transport{}, Timeout: 5 * time.Second}
	defer client.CloseIdleConnections()
	for path, code := range map[string]int{"/api/orders/Notify": 404, "/hooks/event?id=1&id=2": 201, "/hooks/unknown": 404} {
		r, err := http.NewRequestWithContext(t.Context(), "POST", "http://"+srv.Addrs()[0].String()+path, bytes.NewReader(data))
		if err != nil {
			t.Fatal(err)
		}
		r.Host = b.Host
		r.Header.Set("Content-Type", "application/octet-stream")
		r.Header.Add("X-Signature", "one")
		r.Header.Add("X-Signature", "two")
		r.Header.Set("Cookie", "ignored")
		rsp, err := client.Do(r)
		if err != nil {
			t.Fatal(err)
		}
		body, err := io.ReadAll(rsp.Body)
		rsp.Body.Close()
		if err != nil || rsp.StatusCode != code || code == 201 && (string(body) != "<ack/>" || len(rsp.Cookies()) != 2) {
			t.Fatalf("binding %s: %d, %v", path, rsp.StatusCode, err)
		}
	}
	if calls.Load() != 1 {
		t.Fatal("misrouted raw RPC")
	}
	for _, out := range []*rawhttp.RawRsp{
		{HttpCode: 204, Body: data}, {HttpCode: 200, ContentType: "bad\nvalue"}, {HttpCode: 200, Body: make([]byte, maxRequestBody+1)},
		{HttpCode: 200, Headers: []*rawhttp.RawHeader{{Name: "Connection", Value: "close"}}},
		{HttpCode: 200, Headers: []*rawhttp.RawHeader{{Name: "Set-Cookie", Value: "bad\rvalue"}}},
	} {
		if _, ok := rawResponseHeaders(b, out); ok {
			t.Fatal("accepted invalid response")
		}
	}
}

func TestMonitorLoginAndForwardAuth(t *testing.T) {
	g := rawTestGateway(t, monitorRoute)
	key := make([]byte, 32)
	rand.Read(key)
	file := filepath.Join(t.TempDir(), "key")
	if err := os.WriteFile(file, []byte(hex.EncodeToString(key)), 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("AIRIM_MONITOR_KEY_FILE", file)
	t.Setenv("AIRIM_GRAFANA_PUBLIC_URL", "https://admin.test/grafana/")
	g.trustedProxies, _ = parseTrustedProxies("127.0.0.1/32")
	if err := g.configureMonitor(); err != nil {
		t.Fatal(err)
	}
	const id = "3a6b902f-6b21-4eb5-896c-dcca4c506c08"
	now := time.Now()
	login := httptest.NewRequest("POST", "/api/admin/Login", nil)
	login.RemoteAddr = "127.0.0.1:4222"
	login.Host = "admin.test"
	login.Header.Set("Origin", "https://admin.test")
	login.Header.Set("X-Forwarded-Proto", "https")
	respond := func(method, data string) []*http.Cookie {
		w := httptest.NewRecorder()
		g.monitor.onResponse(w.Header(), login, method, []byte(data), now)
		return w.Result().Cookies()
	}
	if len(respond("Login", `{"status":{"code":10001}}`)) != 0 {
		t.Fatal("issued cookie on login error")
	}
	result := fmt.Sprintf(`{"session_token":"adm_%s","expires_at":%d}`, id, now.Add(24*time.Hour).Unix())
	cookies := respond("Login", result)
	if len(cookies) != 1 {
		t.Fatal("expected monitor cookie")
	}
	c := cookies[0]
	if !c.Secure || !c.HttpOnly || c.Path != "/grafana/" || c.Domain != "" || c.SameSite != http.SameSiteStrictMode || c.MaxAge != 86400 || strings.Contains(c.Value, id) {
		t.Fatal("unsafe monitor cookie")
	}
	r := httptest.NewRequest("GET", monitorPath, nil)
	r.RemoteAddr = login.RemoteAddr
	r.AddCookie(c)
	for k, v := range map[string]string{"X-Forwarded-Proto": "https", "X-Forwarded-Host": "admin.test", "X-Forwarded-Uri": "/grafana/d/example", "X-Forwarded-Method": "GET"} {
		r.Header.Set(k, v)
	}
	if g.monitor.session(r, now.Add(24*time.Hour)) != "" {
		t.Fatal("cookie outlived session")
	}
	valid := true
	g.getSession = func(_ context.Context, v string) (*session.Session, error) {
		if !valid || v != id {
			return nil, session.ErrNotFound
		}
		return &session.Session{Type: "admin", Key: "7", RbacKey: "admin:7", AccountVersion: 3}, nil
	}
	role := "Viewer"
	g.callRaw = func(ctx context.Context, _, _, _ string, in, out proto.Message) error {
		a, ok := rpc.IdentityFromContext(ctx)
		if !ok || a.Key != "7" || !session.ValidHash(a.SessionHash) || len(in.(*rawhttp.RawReq).Headers) != 2 {
			t.Fatal("unsafe forwarded identity")
		}
		o := out.(*rawhttp.RawRsp)
		o.HttpCode = 204
		o.Headers = []*rawhttp.RawHeader{{Name: userHeader, Value: "airim-admin-7"}, {Name: roleHeader, Value: role}}
		return nil
	}
	check := func(want int) {
		t.Helper()
		w := httptest.NewRecorder()
		g.ServeHTTP(w, r)
		if w.Code != want || want == 204 && (w.Header().Get(roleHeader) != role || w.Body.Len() != 0) || want != 204 && w.Header().Get(userHeader) != "" {
			t.Fatalf("monitor response %d want %d", w.Code, want)
		}
	}
	check(204)
	role = "Editor"
	check(204)
	role = ""
	check(502)
	role = "Viewer"
	r.RemoteAddr = "192.0.2.1:22"
	check(403)
	r.RemoteAddr = login.RemoteAddr
	r.Header.Set("X-Forwarded-Method", "POST")
	check(403)
	r.Header.Set("Origin", "https://admin.test")
	check(204)
	valid = false
	check(401)
	if len(respond("ChangePassword", result)) != 1 || respond("Logout", "{}")[0].MaxAge >= 0 {
		t.Fatal("rotation or logout failed")
	}
	r.Header.Set("Cookie", monitorCookie+"=invalid")
	check(401)
	r = httptest.NewRequest("POST", "/api/"+monitorRoute, strings.NewReader("{}"))
	check(404)
}
func TestMixedRawReplicasAreNotPublic(t *testing.T) {
	node := func(raw bool) serviceNode {
		return serviceNode{Kind: options.ServiceKind_SERVICE_KIND_BIZ, Methods: map[string]methodSpec{"Notify": {RawHTTP: raw, Visibility: options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL}}}
	}
	d := catalogData{Routes: make(map[string]routeRecord), Nodes: map[string]map[string]serviceNode{"orders": {"one": node(true), "two": node(false)}}}
	d.reconcileRoutes()
	if d.Routes["orders/Notify"].public() {
		t.Fatal("mixed modes allowed")
	}
	d.Nodes["orders"]["two"] = node(true)
	d.reconcileRoutes()
	if !d.Routes["orders/Notify"].public() || !d.Routes["orders/Notify"].Spec.RawHTTP {
		t.Fatal("consistent raw mode unavailable")
	}
}
