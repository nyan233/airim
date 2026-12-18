package main

import (
	"io"
	"net/http"
	"net/http/httptest"
	"testing"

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

func TestGatewayHTTP2(t *testing.T) {
	for _, tls := range []bool{false, true} {
		t.Run(map[bool]string{false: "h2c", true: "tls-h2"}[tls], func(t *testing.T) {
			handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				if r.ProtoMajor != 2 {
					t.Errorf("protocol: %s", r.Proto)
				}
				if r.Header.Get("ADMIN_SESSION_ID") != "admin-token" {
					t.Error("session header lost")
				}
				w.Header().Set("Retry-After", "2")
				w.WriteHeader(429)
				_, _ = w.Write([]byte(`{"status":{"code":10004}}`))
			})
			server := httptest.NewUnstartedServer(handler)
			server.Config.Protocols = gatewayProtocols()
			if tls {
				server.EnableHTTP2 = true
				server.StartTLS()
			} else {
				server.Start()
			}
			defer server.Close()
			transport := http.DefaultTransport.(*http.Transport).Clone()
			transport.Protocols = new(http.Protocols)
			if tls {
				transport.Protocols.SetHTTP2(true)
				transport.TLSClientConfig = server.Client().Transport.(*http.Transport).TLSClientConfig
			} else {
				transport.Protocols.SetUnencryptedHTTP2(true)
			}
			defer transport.CloseIdleConnections()
			client := &http.Client{Transport: transport}
			req, _ := http.NewRequestWithContext(t.Context(), "POST", server.URL+"/api/admin/Me", nil)
			req.Header.Set("ADMIN_SESSION_ID", "admin-token")
			res, err := client.Do(req)
			if err != nil {
				t.Fatal(err)
			}
			defer res.Body.Close()
			_, _ = io.Copy(io.Discard, res.Body)
			if res.ProtoMajor != 2 || res.StatusCode != 429 || res.Header.Get("Retry-After") != "2" {
				t.Fatalf("response: %+v", res)
			}
		})
	}
}
