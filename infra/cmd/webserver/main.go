// Command webserver serves the static sites behind Traefik.
package main

import (
	"bytes"
	"errors"
	"flag"
	"fmt"
	"hash/fnv"
	"html"
	"io/fs"
	"log"
	"mime"
	"net"
	"net/http"
	"os"
	"os/signal"
	"path"
	"strconv"
	"strings"
	"syscall"
	"time"

	"github.com/nyan233/ddio"
	dhttp "github.com/nyan233/ddio/http"
	"github.com/pelletier/go-toml/v2"
)

type site struct {
	Host     string   `toml:"host"`
	Prefix   string   `toml:"prefix"`
	Root     string   `toml:"root"`
	Redirect []string `toml:"redirect_from"`
	CSP      string   `toml:"csp"`
	Objects  string   `toml:"objects_origin"`
	Monitor  bool     `toml:"monitor"`
	Health   []string `toml:"health"`
	dir      *os.Root
}

type sites struct {
	Sites []*site `toml:"sites"`
}

func (s *sites) close() {
	for _, v := range s.Sites {
		if v.dir != nil {
			v.dir.Close()
		}
	}
}

func (s *sites) validate() error {
	if len(s.Sites) == 0 {
		return errors.New("no sites configured")
	}
	names := map[string]bool{}
	for i, v := range s.Sites {
		v.Host = strings.ToLower(v.Host)
		if v.Host == "" || strings.ContainsAny(v.Host, " /:") || !strings.HasPrefix(v.Prefix, "/static/") ||
			!strings.HasSuffix(v.Prefix, "/") || path.Clean(v.Prefix)+"/" != v.Prefix || v.Prefix == "/static/" || strings.ContainsAny(v.Prefix, "?#%\\") || v.Root == "" || strings.ContainsAny(v.CSP, "\r\n") {
			return fmt.Errorf("invalid site %d", i)
		}
		for _, prev := range s.Sites[:i] {
			if prev.Host == v.Host && (strings.HasPrefix(prev.Prefix, v.Prefix) || strings.HasPrefix(v.Prefix, prev.Prefix)) {
				return errors.New("overlapping site prefixes")
			}
		}
		for _, alias := range v.Redirect {
			if alias != "/" || names[v.Host] {
				return fmt.Errorf("invalid root redirect on %s", v.Host)
			}
			names[v.Host] = true
		}
		dir, err := os.OpenRoot(v.Root)
		if err != nil {
			return err
		}
		v.dir = dir
	}
	return s.healthy()
}

func (s *sites) healthy() error {
	for _, v := range s.Sites {
		for _, name := range append([]string{"index.html"}, v.Health...) {
			stat, err := v.dir.Stat(name)
			if err != nil {
				return err
			}
			if !stat.Mode().IsRegular() || stat.Size() == 0 {
				return fmt.Errorf("invalid site asset %s", name)
			}
		}
	}
	return nil
}

func (s *sites) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	if r.Method != "GET" && r.Method != "HEAD" {
		w.Header().Set("Allow", "GET, HEAD")
		http.Error(w, "method not allowed", 405)
		return
	}
	p := r.URL.Path
	if p == "/healthz" {
		if s.healthy() != nil {
			http.Error(w, "site unavailable", 503)
			return
		}
		w.WriteHeader(204)
		return
	}
	host := r.Host
	if h, _, err := net.SplitHostPort(host); err == nil {
		host = h
	}
	for _, v := range s.Sites {
		if !strings.EqualFold(host, v.Host) {
			continue
		}
		if p == strings.TrimSuffix(v.Prefix, "/") || p == "/" && len(v.Redirect) > 0 {
			dest := v.Prefix
			if r.URL.RawQuery != "" {
				dest += "?" + r.URL.RawQuery
			}
			http.Redirect(w, r, dest, http.StatusPermanentRedirect)
			return
		}
		if name, ok := strings.CutPrefix(p, v.Prefix); ok {
			if name == "" {
				name = "index.html"
			}
			if fs.ValidPath(name) && name != "." && !strings.ContainsAny(name, "\\:") && !strings.HasPrefix(name, ".") && !strings.Contains(name, "/.") {
				v.serve(w, r, name)
				return
			}
		}
	}
	http.NotFound(w, r)
}

func (v *site) variant(name, header string) (string, string) {
	var br, gzip float64
	for _, field := range strings.Split(header, ",") {
		coding, params, _ := strings.Cut(strings.TrimSpace(field), ";")
		q := 1.0
		if param, ok := strings.CutPrefix(strings.TrimSpace(params), "q="); ok {
			q, _ = strconv.ParseFloat(param, 64)
		}
		if !(q > 0 && q <= 1) {
			continue
		}
		switch strings.ToLower(strings.TrimSpace(coding)) {
		case "br":
			br = q
		case "gzip":
			gzip = q
		}
	}
	// Prefer Brotli on ties, but older releases may only have gzip.
	choices := []struct {
		coding, suffix string
		q              float64
	}{{"br", ".br", br}, {"gzip", ".gz", gzip}}
	if gzip > br {
		choices[0], choices[1] = choices[1], choices[0]
	}
	for _, c := range choices {
		if c.q > 0 {
			if info, err := v.dir.Stat(name + c.suffix); err == nil && info.Mode().IsRegular() {
				return name + c.suffix, c.coding
			}
		}
	}
	return name, ""
}

func (v *site) serve(w http.ResponseWriter, r *http.Request, name string) {
	h := w.Header()
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("Referrer-Policy", "no-referrer")
	if v.CSP != "" {
		h.Set("Content-Security-Policy", v.CSP)
	}
	h.Set("Cache-Control", "no-cache")
	if strings.HasPrefix(name, "assets/") || strings.HasPrefix(name, "runtime/") && strings.Count(name, "/") > 1 {
		h.Set("Cache-Control", "public, max-age=31536000, immutable")
	}
	h.Set("Vary", "Accept-Encoding")
	var meta string
	if name == "index.html" {
		if v.Monitor {
			meta += `<meta name="airim-monitor" content="enabled">`
		}
		if v.Objects != "" {
			meta += `<meta name="airim-objects" content="` + html.EscapeString(v.Objects) + `">`
		}
	}
	selected, enc := name, ""
	if meta == "" {
		selected, enc = v.variant(name, r.Header.Get("Accept-Encoding"))
	}
	f, err := v.dir.Open(selected)
	if err != nil {
		http.NotFound(w, r)
		return
	}
	defer f.Close()
	info, err := f.Stat()
	if err != nil || !info.Mode().IsRegular() {
		http.NotFound(w, r)
		return
	}
	typ := mime.TypeByExtension(path.Ext(name))
	switch path.Ext(name) {
	case ".js", ".mjs":
		typ = "text/javascript; charset=utf-8"
	case ".wasm":
		typ = "application/wasm"
	}
	if typ != "" {
		h.Set("Content-Type", typ)
	}
	if enc != "" {
		h.Set("Content-Encoding", enc)
	}
	tag := fnv.New64a()
	tag.Write([]byte(meta))
	h.Set("ETag", fmt.Sprintf("\"%x-%x-%s-%x\"", info.ModTime().UnixNano(), info.Size(), enc, tag.Sum64()))
	if meta != "" {
		html, err := v.dir.ReadFile(name)
		if err != nil {
			http.NotFound(w, r)
			return
		}
		html = bytes.Replace(html, []byte("</head>"), []byte(meta+"</head>"), 1)
		http.ServeContent(w, r, name, time.Time{}, bytes.NewReader(html))
		return
	}
	http.ServeContent(w, r, name, info.ModTime(), f)
}

func run() error {
	name := flag.String("config", "/etc/airim/web.toml", "site configuration")
	addr := flag.String("listen", ":8080", "HTTP bind address")
	flag.Parse()
	src, err := os.ReadFile(*name)
	if err != nil {
		return err
	}
	var handler sites
	if err = toml.NewDecoder(strings.NewReader(os.ExpandEnv(string(src)))).DisallowUnknownFields().Decode(&handler); err != nil {
		return err
	}
	defer handler.close()
	if err = handler.validate(); err != nil {
		return err
	}
	server, err := dhttp.NewServer(dhttp.ServerConfig{Engine: ddio.EngineConfig{MultiAddr: []string{*addr}}, Handler: &handler, IdleTimeout: time.Minute})
	if err != nil {
		return err
	}
	stop := make(chan os.Signal, 1)
	signal.Notify(stop, os.Interrupt, syscall.SIGTERM)
	defer signal.Stop(stop)
	go func() { <-stop; server.Stop() }()
	return server.Wait()
}

func main() {
	if err := run(); err != nil {
		log.Fatal(err)
	}
}
