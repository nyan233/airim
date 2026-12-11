package main

import (
	"fmt"
	"io/fs"
	"net/http"
	"path"
	"strings"
)

func withAdminWeb(api http.Handler, assets fs.FS) (http.Handler, error) {
	index, err := fs.Stat(assets, "index.html")
	if err != nil {
		return nil, fmt.Errorf("load adminweb entry page: %w", err)
	}
	if !index.Mode().IsRegular() {
		return nil, fmt.Errorf("adminweb index.html must be a regular file")
	}
	mux := http.NewServeMux()
	mux.HandleFunc("GET /admin/{$}", func(w http.ResponseWriter, r *http.Request) {
		serveAdminAsset(w, r, assets, "index.html", "text/html; charset=utf-8")
	})
	mux.HandleFunc("GET /admin/{name...}", func(w http.ResponseWriter, r *http.Request) {
		name := r.PathValue("name")
		if !fs.ValidPath(name) || (strings.Contains(name, "/") && !strings.HasPrefix(name, "assets/")) {
			http.NotFound(w, r)
			return
		}
		info, err := fs.Stat(assets, name)
		if err != nil || !info.Mode().IsRegular() {
			http.NotFound(w, r)
			return
		}
		switch path.Ext(name) {
		case ".css":
			serveAdminAsset(w, r, assets, name, "text/css; charset=utf-8")
		case ".js":
			serveAdminAsset(w, r, assets, name, "text/javascript; charset=utf-8")
		case ".woff":
			serveAdminAsset(w, r, assets, name, "font/woff")
		case ".woff2":
			serveAdminAsset(w, r, assets, name, "font/woff2")
		case ".ttf":
			serveAdminAsset(w, r, assets, name, "font/ttf")
		default:
			http.NotFound(w, r)
		}
	})
	mux.Handle("/admin/", http.NotFoundHandler())
	mux.Handle("/", api)
	return mux, nil
}

func serveAdminAsset(w http.ResponseWriter, r *http.Request, assets fs.FS, name, contentType string) {
	w.Header().Set("Cache-Control", "no-cache")
	w.Header().Set("X-Content-Type-Options", "nosniff")
	w.Header().Set("Referrer-Policy", "no-referrer")
	w.Header().Set("Content-Security-Policy", "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self' data:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'")
	w.Header().Set("Content-Type", contentType)
	http.ServeFileFS(w, r, assets, name)
}
