package main

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
)

const dualEndpoints = `{"hosts":["im.example.org","api.example.org"],"lan_mqtt":"wss://192.0.2.1/mqtt","public_mqtt":"wss://mqtt.example.org/mqtt","lan_objects":"https://192.0.2.1:9443","public_objects":"https://s3.example.org"}`

func TestPublicEndpoints(t *testing.T) {
	const original = `{"id":18446744073709551614,"mqtt_url": "wss://192.0.2.1/mqtt","parts":[{"upload_url":"https://192.0.2.1:9443/a%2Bb?z=2\u0026a=%2F1"}],"asset":{"file_url":"https://192.0.2.1:9443/b","thumbnail_url":"https://192.0.2.1:9443/c"},"avatar_url":"https://192.0.2.1:9443/d","user_avatar":"https://192.0.2.1:9443/e"}`
	want := strings.ReplaceAll(original, "192.0.2.1:9443", "s3.example.org")
	want = strings.ReplaceAll(want, "192.0.2.1", "mqtt.example.org")
	g, err := newGateway("", httpCatalog("user/GetProfile"), limiterFunc(permit),
		func(context.Context, string) ([]rpc.Node, error) {
			return []rpc.Node{{ID: "node", Address: "user:5000"}}, nil
		},
		func(context.Context, string, string, string, []byte) ([]byte, error) { return []byte(original), nil })
	if err != nil {
		t.Fatal(err)
	}
	g.publicEndpoints, err = parsePublicEndpoints(dualEndpoints)
	if err != nil {
		t.Fatal(err)
	}
	for _, host := range []string{"im.example.org", "API.EXAMPLE.ORG:443", "im.example.org.", "192.0.2.1", "wrong.example.org", "im.example.org.attacker.test", "im.example.org:8443"} {
		req := httptest.NewRequest(http.MethodPost, "https://"+host+"/api/user/GetProfile", strings.NewReader("{}"))
		req.Header.Set("X-Forwarded-Host", "im.example.org")
		w := httptest.NewRecorder()
		g.ServeHTTP(w, req)
		expect := original
		if host == "im.example.org" || host == "API.EXAMPLE.ORG:443" || host == "im.example.org." {
			expect = want
		}
		if w.Code != 200 || w.Body.String() != expect {
			t.Fatalf("host %s: HTTP %d, got %s", host, w.Code, w.Body.String())
		}
	}
	const other = `{"text":"\"file_url\":\"https://192.0.2.1:9443/text\"","url":"https://192.0.2.1:9443/a","avatar_url":"https://192.0.2.1:94435/b","mqtt_url":"wss://192.0.2.1/mqtt-more","file_url":"https://other.example.org/x"}`
	if got := g.publicEndpoints.forHost("im.example.org", []byte(other)); string(got) != other {
		t.Fatalf("unexpected rewrite: %s", got)
	}
}

func TestPublicEndpointsConfig(t *testing.T) {
	disabled, err := parsePublicEndpoints("")
	if err != nil || disabled != nil || string(disabled.forHost("im.example.org", []byte("same"))) != "same" {
		t.Fatal("disabled")
	}
	for _, bad := range []string{"{", "{}", strings.Replace(dualEndpoints, "im.example.org", "*", 1), strings.Replace(dualEndpoints, "wss://", "ws://", 1), strings.Replace(dualEndpoints, "s3.example.org", "u@host", 1), strings.Replace(dualEndpoints, "s3.example.org", "host/path", 1)} {
		if _, err := parsePublicEndpoints(bad); err == nil {
			t.Fatal("accepted malformed or unsafe mapping")
		}
	}
}
