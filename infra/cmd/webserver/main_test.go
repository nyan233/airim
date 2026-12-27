package main

import (
	"bytes"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
	"time"
)

func TestSiteListener(t *testing.T) {
	dir := t.TempDir()
	data := bytes.Repeat([]byte("static content\n"), 12000)
	for name, body := range map[string][]byte{"index.html": data, "app.js": data, "app.js.br": []byte("brotli")} {
		if err := os.WriteFile(filepath.Join(dir, name), body, 0600); err != nil {
			t.Fatal(err)
		}
	}
	s := sites{Sites: []*site{{Host: "im", Prefix: "/static/im/", Root: dir}}}
	defer s.close()
	if err := s.validate(); err != nil {
		t.Fatal(err)
	}
	srv, err := listenSites("127.0.0.1:0", &s)
	if err != nil {
		t.Fatal(err)
	}
	defer srv.Close()
	client := &http.Client{Transport: &http.Transport{DisableCompression: true, MaxConnsPerHost: 1}, Timeout: 5 * time.Second}
	defer client.CloseIdleConnections()
	fetch := func(method, path string, headers http.Header, status int, body []byte) http.Header {
		t.Helper()
		req, err := http.NewRequestWithContext(t.Context(), method, "http://"+srv.Addrs()[0].String()+path, nil)
		if err != nil {
			t.Fatal(err)
		}
		req.Host = "im"
		if headers != nil {
			req.Header = headers
		}
		rsp, err := client.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		defer rsp.Body.Close()
		got, err := io.ReadAll(rsp.Body)
		if err != nil || rsp.StatusCode != status || !bytes.Equal(got, body) {
			t.Fatalf("%s %s: status=%d bytes=%d error=%v", method, path, rsp.StatusCode, len(got), err)
		}
		return rsp.Header
	}
	const path = "/static/im/app.js?v=1"
	h := fetch("GET", path, nil, 200, data)
	if h.Get("ETag") == "" || h.Get("Content-Type") != "text/javascript; charset=utf-8" {
		t.Fatal(h)
	}
	fetch("HEAD", path, nil, 200, nil)
	fetch("GET", path, http.Header{"If-None-Match": {h.Get("ETag")}}, 304, nil)
	fetch("GET", path, http.Header{"Range": {"bytes=8-21"}}, 206, data[8:22])
	h = fetch("GET", path, http.Header{"Accept-Encoding": {"br"}}, 200, []byte("brotli"))
	if h.Get("Content-Encoding") != "br" {
		t.Fatal(h)
	}
	fetch("GET", "/healthz", nil, 204, nil)
}

func TestSites(t *testing.T) {
	var s sites
	for _, host := range []string{"im", "admin"} {
		dir := t.TempDir()
		for name, data := range map[string]string{"index.html": "<head></head>" + host, "x.js": "source", "x.js.br": "compressed", "x.wasm": "wasm", "x.wasm.gz": "legacy", "x.js.gz": "gzipped"} {
			if err := os.WriteFile(filepath.Join(dir, name), []byte(data), 0644); err != nil {
				t.Fatal(err)
			}
		}
		s.Sites = append(s.Sites, &site{Host: host, Prefix: "/static/" + host + "/", Redirect: []string{"/"}, Root: dir, Monitor: host == "admin"})
	}
	defer s.close()
	if err := s.validate(); err != nil {
		t.Fatal(err)
	}
	req := func(host, method, p string, headers ...string) *httptest.ResponseRecorder {
		r := httptest.NewRequest(method, p, nil)
		r.Host = host
		for i := 0; i < len(headers); i += 2 {
			r.Header.Set(headers[i], headers[i+1])
		}
		w := httptest.NewRecorder()
		s.ServeHTTP(w, r)
		return w
	}
	if w := req("im", "GET", "/?a=b"); w.Code != 308 || w.Header().Get("Location") != "/static/im/?a=b" {
		t.Fatal(w)
	}
	if w := req("admin", "GET", "/static/admin/"); w.Body.String() != `<head><meta name="airim-monitor" content="enabled"></head>admin` {
		t.Fatal(w)
	}
	for _, p := range []string{"/static/admin/", "/static/imx/", "/static/im/%2e%2e/x.js", "/static/im/no.js", "/api/admin/Login", "/static/im//x.js"} {
		if w := req("im", "GET", p); w.Code != 404 {
			t.Fatalf("%s served", p)
		}
	}
	if req("im", "POST", "/static/im/").Code != 405 || req("unknown", "GET", "/").Code != 404 {
		t.Fatal("route isolation")
	}
	if w := req("im", "HEAD", "/static/im/x.wasm"); w.Header().Get("Content-Type") != "application/wasm" || w.Body.Len() != 0 {
		t.Fatal(w)
	}
	for _, test := range []struct{ path, accept, want, body string }{
		{"x.js", "gzip, deflate, br, zstd", "br", "compressed"},
		{"x.js", "br;q=0.4, gzip", "gzip", "gzipped"},
		{"x.js", "gzip;q=0, br;q=0", "", "source"},
		{"x.wasm", "br, gzip;q=0.5", "gzip", "legacy"},
		{"x.wasm", "br, gzip;q=0", "", "wasm"},
	} {
		w := req("im", "GET", "/static/im/"+test.path, "Accept-Encoding", test.accept)
		if w.Header().Get("Content-Encoding") != test.want || w.Body.String() != test.body || w.Header().Get("Vary") != "Accept-Encoding" {
			t.Errorf("%s with %q: %v", test.path, test.accept, w)
		}
	}
	w := req("im", "GET", "/static/im/x.js", "Accept-Encoding", "br")
	if w.Header().Get("Content-Encoding") != "br" || w.Body.String() != "compressed" {
		t.Fatal(w)
	}
	if req("im", "GET", "/static/im/x.js", "Accept-Encoding", "br", "If-None-Match", w.Header().Get("ETag")).Code != 304 {
		t.Fatal("missing 304")
	}
	if req("im", "GET", "/healthz").Code != 204 {
		t.Fatal("health check")
	}
}
