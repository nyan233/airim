//go:build !js

package core

import (
	"bufio"
	"bytes"
	"context"
	"encoding/base64"
	"encoding/binary"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"strconv"
	"sync/atomic"
	"testing"
	"time"

	pb "github.com/nyan233/airim/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

// A loopback SOCKS5 fixture. It terminates requests locally, never connecting
// to the requested destination, even when a test passes it a public address.
func socksFixture(t *testing.T, reject bool) (string, <-chan string) {
	t.Helper()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { listener.Close() })
	seen := make(chan string, 32)
	go func() {
		for {
			conn, err := listener.Accept()
			if err != nil {
				return
			}
			go func() {
				defer conn.Close()
				conn.SetDeadline(time.Now().Add(5 * time.Second))
				read := func(n int) []byte {
					b := make([]byte, n)
					if _, err := io.ReadFull(conn, b); err != nil {
						return nil
					}
					return b
				}
				if !bytes.Equal(read(3), []byte{5, 1, 0}) {
					return
				}
				conn.Write([]byte{5, 0})
				h := read(4)
				if len(h) != 4 || !bytes.Equal(h[:3], []byte{5, 1, 0}) {
					return
				}
				var host string
				switch h[3] {
				case 1:
					host = net.IP(read(4)).String()
				case 3:
					n := read(1)
					if len(n) == 0 {
						return
					}
					host = string(read(int(n[0])))
				case 4:
					host = net.IP(read(16)).String()
				default:
					return
				}
				port := read(2)
				if len(port) != 2 {
					return
				}
				seen <- net.JoinHostPort(host, strconv.Itoa(int(binary.BigEndian.Uint16(port))))
				if reject {
					conn.Write([]byte{5, 5, 0, 1, 0, 0, 0, 0, 0, 0})
					return
				}
				conn.Write([]byte{5, 0, 0, 1, 127, 0, 0, 1, 0, 1})
				req, err := http.ReadRequest(bufio.NewReader(conn))
				if err != nil {
					return
				} // TestProxy sends no HTTP data.
				defer req.Body.Close()
				io.Copy(io.Discard, req.Body)
				status, body := 200, "{}"
				switch req.URL.Path {
				case "/mqtt":
					seen <- req.Header.Get("Sec-WebSocket-Protocol")
					status = 503
				case "/uploads/test":
					status = 200
					body = ""
				case "/objects/test":
					if req.Header.Get("IM_SESSION_ID") != "" {
						status = 403
					}
					body = "proxy-image"
				case "/":
					body = "<title>preview</title>"
				}
				fmt.Fprintf(conn, "HTTP/1.1 %d Response\r\nContent-Type: text/html\r\nETag: test\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s", status, len(body), body)
			}()
		}
	}()
	return listener.Addr().String(), seen
}

func requireRoute(t *testing.T, seen <-chan string, want string) {
	t.Helper()
	select {
	case got := <-seen:
		if got != want {
			t.Fatalf("expected %q, got %q", want, got)
		}
	case <-time.After(3 * time.Second):
		t.Fatalf("no proxy request to %s", want)
	}
}

func TestProxyIsolationNoBypassAndDisable(t *testing.T) {
	var direct atomic.Int32
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		direct.Add(1)
		io.WriteString(w, "{}")
	}))
	defer server.Close()
	g, err := NewGateway(server.URL)
	if err != nil {
		t.Fatal(err)
	}
	addr, seen := socksFixture(t, false)
	bad, rejected := socksFixture(t, true)
	r, err := NewRuntime(g, &RuntimeOptions{ProxyAddress: addr})
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	other, err := NewRuntime(g, nil)
	if err != nil {
		t.Fatal(err)
	}
	defer other.Close()
	call := func(runtime *Runtime) error {
		_, err := runtime.Invoke(t.Context(), &userpb.GetProfileRequest{UserId: 1}, "user/GetProfile")
		return err
	}
	initial := r.Snapshot()
	if err := r.TestProxy(t.Context(), bad); err == nil {
		t.Fatal("proxy refusal reported as success")
	}
	requireRoute(t, rejected, server.Listener.Addr().String())
	for _, raw := range []string{"http://example:8080", "user@localhost:1080", "::1:1080", "host:0", "host:65536", ":80", "127.0.0.1:80/path"} {
		if err := r.SetProxy(raw); err == nil {
			t.Fatalf("accepted invalid proxy %q", raw)
		}
	}
	if err := call(r); err != nil {
		t.Fatal(err)
	}
	requireRoute(t, seen, server.Listener.Addr().String())
	if err := r.SetProxy(bad); err != nil {
		t.Fatal(err)
	}
	if err := call(r); err == nil {
		t.Fatal("request bypassed rejected proxy")
	}
	if direct.Load() != 0 {
		t.Fatal("direct traffic with SOCKS5 enabled")
	}
	if err := call(other); err != nil || direct.Load() != 1 {
		t.Fatal("proxy affected another runtime", err)
	}
	if err := r.SetProxy(""); err != nil {
		t.Fatal(err)
	}
	if err := call(r); err != nil || direct.Load() != 2 {
		t.Fatal("direct route not restored", err)
	}
	if _, err := r.ProxyAvatar(t.Context(), server.URL); err == nil {
		t.Fatal("stale image bypassed proxy")
	}
	if !proto.Equal(initial, r.Snapshot()) {
		t.Fatal("changed device state while switching proxy")
	}
}

func TestProxyTargetAndMedia(t *testing.T) {
	address, seen := socksFixture(t, false)
	g, _ := NewGateway("https://im.invalid/base")
	r, err := NewRuntime(g, &RuntimeOptions{ProxyAddress: address})
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	if err := r.TestProxy(t.Context(), address); err != nil {
		t.Fatal(err)
	}
	requireRoute(t, seen, "im.invalid:443")
	url := "http://avatar.invalid/objects/test"
	r.endpoint = "http://localhost"
	_, err = r.putFilePart(t.Context(), "http://localhost/uploads/test"+partQuery, []byte("fixture"))
	if err != nil {
		t.Fatal(err)
	}
	requireRoute(t, seen, "localhost:80")
	if img, err := r.ProxyAvatar(t.Context(), url); err != nil || string(img) != "proxy-image" {
		t.Fatal("avatar", err)
	}
	requireRoute(t, seen, "avatar.invalid:80")
	if _, err := r.Invoke(t.Context(), &pb.LinkPreviewRequest{Url: "http://127.0.0.1/"}, "local/PreviewLink"); err == nil {
		t.Fatal("private preview allowed")
	}
	if _, err := r.Invoke(t.Context(), &pb.LinkPreviewRequest{Url: "http://1.1.1.1/"}, "local/PreviewLink"); err != nil {
		t.Fatal(err)
	}
	requireRoute(t, seen, "1.1.1.1:80")
}

func TestProxyChangeRestartsRealtime(t *testing.T) {
	first, seen := socksFixture(t, false)
	second, next := socksFixture(t, false)
	g, _ := NewGateway("http://gateway.invalid")
	r, err := NewRuntime(g, &RuntimeOptions{ProxyAddress: first, Initial: &pb.RuntimeState{
		GatewayEndpoint: g.canonicalURL, DeviceInstanceId: "test",
		Session: &userpb.AuthResponse{
			SessionToken: "fixture",
			DeviceId:     "d_00000000000000000000000000000000",
			DeviceKey:    base64.RawURLEncoding.EncodeToString(make([]byte, 32)),
			MqttUrl:      "ws://live.invalid/mqtt",
			MqttTopic:    "test",
			ExpiresAt:    time.Now().Unix() + 600,
		},
	}})
	if err != nil {
		t.Fatal(err)
	}
	defer r.Close()
	r.Start(context.Background())
	requireRoute(t, seen, "live.invalid:80")
	requireRoute(t, seen, "mqtt")
	if err := r.SetProxy(second); err != nil {
		t.Fatal(err)
	}
	requireRoute(t, next, "live.invalid:80")
	requireRoute(t, next, "mqtt")
}
