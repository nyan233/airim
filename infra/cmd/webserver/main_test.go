package main

import (
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
)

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
