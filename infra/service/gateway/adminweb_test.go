package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"testing/fstest"
)

func TestAdminWebServesAssetsAndLeavesAPIOnTheGateway(t *testing.T) {
	var apiPath string
	api := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		apiPath = r.URL.Path
		w.WriteHeader(http.StatusAccepted)
	})
	handler, err := withAdminWeb(api, fstest.MapFS{
		"index.html":         {Data: []byte("<title>airim Admin</title>")},
		"app.js":             {Data: []byte("export {};")},
		"private.txt":        {Data: []byte("private")},
		"assets/app.js":      {Data: []byte("export {}; ")},
		"assets/theme.css":   {Data: []byte("body {}")},
		"assets/icons.woff":  {Data: []byte("font")},
		"assets/private.map": {Data: []byte("source")},
	})
	if err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		method, route string
		status        int
	}{
		{http.MethodGet, "/admin", http.StatusMovedPermanently},
		{http.MethodGet, "/admin/", http.StatusOK},
		{http.MethodGet, "/admin/app.js", http.StatusOK},
		{http.MethodGet, "/admin/private.txt", http.StatusNotFound},
		{http.MethodGet, "/admin/assets/app.js", http.StatusOK},
		{http.MethodGet, "/admin/assets/theme.css", http.StatusOK},
		{http.MethodGet, "/admin/assets/icons.woff", http.StatusOK},
		{http.MethodGet, "/admin/assets/private.map", http.StatusNotFound},
		{http.MethodGet, "/admin/assets/", http.StatusNotFound},
		{http.MethodGet, "/admin/subdir/", http.StatusNotFound},
		{http.MethodPost, "/admin/", http.StatusNotFound},
		{http.MethodPost, "/api/admin/ListUsers", http.StatusAccepted},
	} {
		t.Run(tc.method+" "+tc.route, func(t *testing.T) {
			res := httptest.NewRecorder()
			handler.ServeHTTP(res, httptest.NewRequest(tc.method, tc.route, nil))
			if res.Code != tc.status {
				t.Fatalf("HTTP %d, want %d", res.Code, tc.status)
			}
			if tc.route == "/admin/" && tc.method == http.MethodGet {
				if !strings.Contains(res.Body.String(), "airim Admin") || res.Header().Get("Content-Security-Policy") == "" {
					t.Fatal("entry page or content policy missing")
				}
			}
		})
	}
	if apiPath != "/api/admin/ListUsers" {
		t.Fatalf("unexpected API path %q", apiPath)
	}
}
