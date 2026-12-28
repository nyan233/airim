//go:build !js

package core

import (
	"context"
	"encoding/base64"
	"errors"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/netip"
	"net/url"
	"slices"
	"strings"
	"sync/atomic"
	"testing"
	"testing/synctest"
	"time"

	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

type dnsTransport func(*http.Request) (*http.Response, error)

func (f dnsTransport) RoundTrip(req *http.Request) (*http.Response, error) {
	return f(req)
}

func dnsResponse(body string) *http.Response {
	return &http.Response{StatusCode: 200, Header: make(http.Header), Body: io.NopCloser(strings.NewReader(body))}
}

func dnsRuntime(t *testing.T, transport *http.Transport, resolver dnsTransport) *Runtime {
	t.Helper()
	g, _ := NewGateway("https://im.example.com")
	g.http.Transport = transport
	r, err := NewRuntime(g, &RuntimeOptions{TencentHTTPDNSToken: "test+only&fixture"})
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { r.Close() })
	r.network.dns.client.Transport = resolver
	if data, _ := proto.Marshal(r.Snapshot()); strings.Contains(string(data), "test+only") {
		t.Fatal("resolver credentials leaked to snapshot")
	}
	return r
}

func TestTencentDNSOptIn(t *testing.T) {
	for _, tc := range []struct{ endpoint, token string }{
		{"https://im.example.com", ""}, {"https://im.example.com", "  "},
		{"http://im.example.com", "test"}, {"https://localhost", "test"},
		{"https://im.local", "test"}, {"https://im.lan", "test"},
		{"https://192.168.1.2", "test"}, {"https://[::1]", "test"},
	} {
		g, _ := NewGateway(tc.endpoint)
		r, err := NewRuntime(g, &RuntimeOptions{TencentHTTPDNSToken: tc.token})
		if err != nil {
			t.Fatal(err)
		}
		if r.network.dns != nil || r.network.base != nil {
			t.Fatalf("changed default route for %s", tc.endpoint)
		}
		r.Close()
	}
	base := &http.Transport{Proxy: http.ProxyURL(&url.URL{Scheme: "http", Host: "proxy.example.com"})}
	r := dnsRuntime(t, base, nil)
	req, _ := http.NewRequest("GET", r.endpoint, nil)
	if r.network.dns.handles(req) {
		t.Fatal("bypassed environment proxy")
	}
}

func TestTencentDNSParse(t *testing.T) {
	for _, bad := range []string{"", "0-0", "not-an-ip,90-0", "1.1.1.1-0", "1.1.1.1,0-0", "1.1.1.1,4294967296-0",
		"127.0.0.1,90-0", "10.0.0.1,90-0", "0-::1,90", "0-1.1.1.1,90", "1.1.1.1,60-0\nother"} {
		if parseTencentAnswer(bad) != nil {
			t.Fatalf("accepted %q", bad)
		}
	}
	for _, tc := range []struct {
		wire, first string
		seconds     int
	}{
		{"1.1.1.1,99-0", "1.1.1.1", 99},
		{"0-2606:4700:4700::1111,9999", "2606:4700:4700::1111", 600},
		{"1.1.1.1;8.8.8.8,120-2606:4700:4700::1111,60", "1.1.1.1", 60},
	} {
		a := parseTencentAnswer(tc.wire)
		if a == nil || a.ips[0].String() != tc.first || a.ttl != time.Duration(tc.seconds)*time.Second {
			t.Errorf("bad answer for %s: %+v", tc.wire, a)
		}
	}
}

func TestTencentDNSCache(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		var queries atomic.Int32
		r := dnsRuntime(t, &http.Transport{}, func(req *http.Request) (*http.Response, error) {
			n := queries.Add(1)
			time.Sleep(10 * time.Millisecond)
			if n == 2 || n == 3 {
				return dnsResponse("0-0"), nil
			}
			return dnsResponse("1.1.1.1,120-0"), nil
		})
		d := r.network.dns
		source := netip.MustParseAddr("10.0.0.1")
		get := func() *dnsAnswer { return d.lookup(t.Context(), d.gateway, source) }
		results := make(chan *dnsAnswer, 10)
		for range cap(results) {
			go func() { results <- get() }()
		}
		first := <-results
		for i := 1; i < cap(results); i++ {
			if a := <-results; a == nil || a != first {
				t.Fatal("concurrent misses did not share an answer")
			}
		}
		time.Sleep(89 * time.Second)
		if get() != first || queries.Load() != 1 {
			t.Fatal("refreshed too soon")
		}
		time.Sleep(time.Second)
		if get() != first {
			t.Fatal("lost valid answer while refreshing")
		}
		synctest.Wait()
		if queries.Load() != 2 {
			t.Fatal("expected async refresh at 75% TTL")
		}
		time.Sleep(31 * time.Second)
		if get() != nil || get() != nil || queries.Load() != 3 {
			t.Fatal("served an expired address or retried too often")
		}
		time.Sleep(5 * time.Second)
		if get() == nil || queries.Load() != 4 {
			t.Fatal("failed to recover")
		}
		source = netip.MustParseAddr("10.0.0.2")
		if get() == nil || queries.Load() != 5 {
			t.Fatal("reused an address on a new network")
		}
	})
}

func TestTencentDNSCanceledWaiterAndProxySwitch(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		var queries atomic.Int32
		r := dnsRuntime(t, &http.Transport{}, func(req *http.Request) (*http.Response, error) {
			if queries.Add(1) == 1 {
				<-req.Context().Done()
				return nil, req.Context().Err()
			}
			return dnsResponse("8.8.8.8,60-0"), nil
		})
		d := r.network.dns
		get := func(ctx context.Context) *dnsAnswer { return d.lookup(ctx, d.gateway, netip.Addr{}) }
		ctx, cancel := context.WithCancel(t.Context())
		done := make(chan *dnsAnswer, 2)
		go func() { done <- get(ctx) }()
		go func() { done <- get(t.Context()) }()
		synctest.Wait()
		cancel()
		if <-done != nil {
			t.Fatal("canceled waiter got a result")
		}
		if err := r.SetProxy("127.0.0.1:1080"); err != nil {
			t.Fatal(err)
		}
		if <-done != nil || get(t.Context()) != nil || queries.Load() != 1 {
			t.Fatal("lookup survived switching to SOCKS5")
		}
		if err := r.SetProxy(""); err != nil || get(t.Context()) == nil || queries.Load() != 2 {
			t.Fatal("direct route did not recover with a fresh lookup", err)
		}
	})
}

func TestTencentDNSProxyInterruptDoesNotDialDirectly(t *testing.T) {
	started := make(chan struct{})
	base := &http.Transport{DialContext: func(context.Context, string, string) (net.Conn, error) {
		t.Error("unexpected direct dial after SOCKS5 was enabled")
		return nil, errors.New("unexpected dial")
	}}
	r := dnsRuntime(t, base, func(req *http.Request) (*http.Response, error) {
		close(started)
		<-req.Context().Done()
		return nil, req.Context().Err()
	})
	done := make(chan error, 1)
	go func() {
		_, err := r.network.dns.dialContext(t.Context(), "tcp", "im.example.com:443")
		done <- err
	}()
	<-started
	if err := r.SetProxy("127.0.0.1:1080"); err != nil {
		t.Fatal(err)
	}
	if err := <-done; !errors.Is(err, context.Canceled) {
		t.Fatal("expected pending dial to stop", err)
	}
}

func TestTencentDNSTimeoutSwitchesResolver(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		r := dnsRuntime(t, &http.Transport{}, func(req *http.Request) (*http.Response, error) {
			switch req.URL.Host {
			case "119.29.29.99":
				<-req.Context().Done()
				return nil, req.Context().Err()
			case "119.28.28.99":
				return dnsResponse("1.1.1.1,90-0"), nil
			default:
				t.Error("unexpected DNS endpoint")
				return nil, errors.New("unexpected DNS endpoint")
			}
		})
		d := r.network.dns
		start := time.Now()
		if d.lookup(t.Context(), d.gateway, netip.Addr{}) == nil || time.Since(start) != d.client.Timeout {
			t.Fatal("expected bounded wait for the primary and an answer from the alternate")
		}
	})
}

func TestTencentDNSFallback(t *testing.T) {
	for _, tc := range []struct {
		name, wire string
		status     int
		want       []string
	}{
		{"unauthorized", "", 401, nil},
		{"malformed", "garbage", 200, nil},
		{"redirect", "", 307, nil},
		{"unreachable", "1.1.1.1;8.8.8.8,120-2606:4700:4700::1111,60", 200,
			[]string{"1.1.1.1:9443", "[2606:4700:4700::1111]:9443", "8.8.8.8:9443"}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			var queries atomic.Int32
			var dials []string
			base := &http.Transport{DialContext: func(ctx context.Context, network, addr string) (net.Conn, error) {
				dials = append(dials, addr)
				return nil, errors.New("unreachable")
			}}
			r := dnsRuntime(t, base, func(req *http.Request) (*http.Response, error) {
				queries.Add(1)
				res := dnsResponse(tc.wire)
				res.StatusCode = tc.status
				res.Header.Set("Location", "https://elsewhere.example.com/")
				return res, nil
			})
			const target = "im.example.com:9443"
			for range 2 {
				_, err := r.network.dns.dialContext(t.Context(), "tcp", target)
				if err == nil || err.Error() != "unreachable" {
					t.Fatal("expected system dial error")
				}
			}
			if queries.Load() != 1 || !slices.Equal(dials, append(tc.want, target, target)) {
				t.Fatalf("queries=%d dials=%v", queries.Load(), dials)
			}
		})
	}
}

func TestTencentDNSNativeRoutes(t *testing.T) {
	seen := make(chan string, 8)
	srv := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
		if req.Host != req.TLS.ServerName {
			t.Errorf("Host=%s SNI=%s", req.Host, req.TLS.ServerName)
		}
		seen <- req.Host + req.RequestURI
		switch req.URL.Path {
		case "/mqtt":
			http.Error(w, "handshake observed", 503)
		case "/upload":
			w.Header().Set("ETag", "part")
		case "/avatar":
			io.WriteString(w, "image")
		default:
			io.WriteString(w, "{}")
		}
	}))
	defer srv.Close()
	base := srv.Client().Transport.(*http.Transport).Clone()
	base.DialContext = func(ctx context.Context, network, address string) (net.Conn, error) {
		if address != "1.1.1.1:443" {
			t.Errorf("unexpected TCP destination %s", address)
		}
		return (&net.Dialer{}).DialContext(ctx, network, srv.Listener.Addr().String())
	}
	queries := make(chan string, 8)
	r := dnsRuntime(t, base, func(req *http.Request) (*http.Response, error) {
		if req.Method != "POST" || req.URL.String() != "https://119.29.29.99/d" ||
			req.PostFormValue("type") != "addrs" || req.PostFormValue("ttl") != "1" ||
			req.PostFormValue("token") != "test+only&fixture" || req.Header.Get("IM_SESSION_ID") != "" {
			t.Error("unexpected DNS request")
		}
		queries <- req.PostFormValue("dn")
		return dnsResponse("1.1.1.1,120-0\n"), nil
	})
	if _, err := r.Invoke(t.Context(), &userpb.GetProfileRequest{UserId: 1}, "user/GetProfile"); err != nil {
		t.Fatal(err)
	}
	requireRoute(t, queries, "im.example.com")
	requireRoute(t, seen, "im.example.com/api/user/GetProfile")
	if _, err := r.putFilePart(t.Context(), "https://objects.example.com/upload"+partQuery, []byte("payload")); err != nil {
		t.Fatal(err)
	}
	requireRoute(t, queries, "objects.example.com")
	requireRoute(t, seen, "objects.example.com/upload"+partQuery)
	if data, err := r.PublicImage(t.Context(), "https://objects.example.com/avatar"); err != nil || string(data) != "image" {
		t.Fatal("public image failed", err)
	}
	requireRoute(t, seen, "objects.example.com/avatar")
	if _, err := r.PublicImage(t.Context(), "https://external.example.com/avatar"); err == nil {
		t.Fatal("untrusted image accepted")
	}
	if _, err := r.ProxyAvatar(t.Context(), "https://objects.example.com/avatar"); err == nil {
		t.Fatal("proxy-only request fell back to HTTPDNS")
	}
	auth := &userpb.AuthResponse{MqttUrl: "wss://rt.example.com/mqtt", DeviceId: "d_00000000000000000000000000000000",
		DeviceKey: base64.RawURLEncoding.EncodeToString(make([]byte, 32))}
	client, err := newMQTTClient(t.Context(), auth, make(chan error, 1), &r.network)
	if err != nil {
		t.Fatal(err)
	}
	token := client.Connect()
	defer client.Disconnect(0)
	requireRoute(t, queries, "rt.example.com")
	requireRoute(t, seen, "rt.example.com/mqtt")
	if !token.WaitTimeout(3*time.Second) || token.Error() == nil {
		t.Fatal("expected simulated handshake failure")
	}
	for _, raw := range []string{"https://unknown.example.com", "http://im.example.com", "https://[::1]"} {
		req, _ := http.NewRequest("GET", raw, nil)
		if r.network.dns.handles(req) {
			t.Fatal("unexpected resolver scope", raw)
		}
	}
}
