package main

import (
	"context"
	"errors"
	"fmt"
	"net/http"
	"os"
	"strings"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rawhttp"
	"github.com/pelletier/go-toml/v2"
	"google.golang.org/protobuf/proto"
)

type rawCaller func(context.Context, string, string, string, proto.Message, proto.Message) error

// Bindings are deliberately independent of the RPC's declared visibility.
// A binding can only narrow the set of methods published in the catalog.
type httpBinding struct {
	Host            string   `toml:"host"`
	Method          string   `toml:"method"`
	Path            string   `toml:"path"`
	Route           string   `toml:"route"`
	RequestHeaders  []string `toml:"request_headers"`
	ResponseHeaders []string `toml:"response_headers"`
	monitor         bool
}

func (b *httpBinding) matches(r *http.Request) bool {
	return r.URL.RawPath == "" && (b.monitor || strings.EqualFold(r.Host, b.Host))
}

func (g *gateway) configureHTTP() error {
	if name := os.Getenv("AIRIM_GATEWAY_RAW_FILE"); name != "" {
		f, err := os.Open(name)
		if err != nil {
			return err
		}
		defer f.Close()
		var config struct {
			Bindings []httpBinding `toml:"bindings"`
		}
		if err := toml.NewDecoder(f).DisallowUnknownFields().Decode(&config); err != nil {
			return err
		}
		for i := range config.Bindings {
			b := &config.Bindings[i]
			if !validRoute(b.Route) || b.Route == monitorRoute || b.Host == "" || b.Method == "" || b.Method != strings.ToUpper(b.Method) ||
				!strings.HasPrefix(b.Path, "/") || strings.HasPrefix(b.Path, "/api/") || strings.HasPrefix(b.Path, "/internal/") ||
				strings.ContainsAny(b.Path, "?#%") || g.bindings[b.Path] != nil {
				return fmt.Errorf("invalid raw HTTP binding %d", i)
			}
			for _, names := range [][]string{b.RequestHeaders, b.ResponseHeaders} {
				seen := map[string]bool{}
				for _, name := range names {
					key := strings.ToLower(name)
					if !validRawName(name) || seen[key] {
						return fmt.Errorf("invalid HTTP header in binding %d", i)
					}
					seen[key] = true
				}
			}
			g.bindings[b.Path] = b
		}
	}
	return g.configureMonitor()
}

func validRawName(name string) bool {
	if name == "" || len(name) > 128 {
		return false
	}
	for _, c := range name {
		if !(c >= 'A' && c <= 'Z' || c >= 'a' && c <= 'z' || c >= '0' && c <= '9' || c == '-' || c == '_') {
			return false
		}
	}
	switch strings.ToLower(name) {
	case "connection", "keep-alive", "proxy-authenticate", "proxy-authorization", "proxy-connection", "te", "trailer", "transfer-encoding", "upgrade",
		"content-length", "content-type", "host", "cookie", "authorization", "admin_session_id", "im_session_id", "merchant_session_id", "bot_token", "x-request-id", "cache-control":
		return false
	}
	return true
}

func validRawValue(value string) bool {
	for i := 0; i < len(value); i++ {
		if value[i] < 32 && value[i] != '\t' || value[i] == 127 {
			return false
		}
	}
	return true
}

func rawRequest(r *http.Request, b *httpBinding, body []byte) (*rawhttp.RawReq, error) {
	uri := r.RequestURI
	if uri == "" {
		uri = r.URL.RequestURI()
	}
	if !strings.HasPrefix(uri, "/") || len(r.Header.Values("Content-Type")) > 1 || len(uri) > 8192 {
		return nil, errors.New("invalid metadata")
	}
	req := &rawhttp.RawReq{Method: r.Method, RequestUri: uri, Host: r.Host, ContentType: r.Header.Get("Content-Type"), Body: body}
	size := len(req.ContentType) + len(req.Host)
	for _, name := range b.RequestHeaders {
		if !validRawName(name) {
			return nil, errors.New("invalid header")
		}
		for _, v := range r.Header.Values(name) {
			if !validRawValue(v) || len(req.Headers) >= 64 {
				return nil, errors.New("invalid header")
			}
			size += len(name) + len(v)
			req.Headers = append(req.Headers, &rawhttp.RawHeader{Name: name, Value: v})
		}
	}
	if size > 16384 {
		return nil, errors.New("header limit exceeded")
	}
	return req, nil
}

func rawResponseHeaders(b *httpBinding, r *rawhttp.RawRsp) (http.Header, bool) {
	code := r.GetHttpCode()
	if code < 200 || code > 599 || len(r.Body) > maxRequestBody || len(r.Headers) > 64 ||
		!validRawValue(r.ContentType) || len(r.ContentType) > 1024 ||
		(code == 204 || code == 205 || code == 304) && len(r.Body) != 0 ||
		r.GetStatus().GetCode() != 0 && code < 400 {
		return nil, false
	}
	h := make(http.Header)
	size := len(r.ContentType)
	for _, pair := range r.Headers {
		name, value := pair.GetName(), pair.GetValue()
		size += len(name) + len(value)
		if size > 16384 || !validRawName(name) || !validRawValue(value) {
			return nil, false
		}
		permitted := false
		for _, allowed := range b.ResponseHeaders {
			if strings.EqualFold(name, allowed) {
				permitted = true
				break
			}
		}
		if !permitted {
			return nil, false
		}
		switch strings.ToLower(name) {
		case "set-cookie", "www-authenticate", "link", "warning":
		default:
			if len(h.Values(name)) != 0 {
				return nil, false
			}
		}
		h.Add(name, value)
	}
	if r.ContentType != "" {
		h.Set("Content-Type", r.ContentType)
	}
	return h, true
}

func (g *gateway) forwardRaw(ctx context.Context, w *statusWriter, r *http.Request, b *httpBinding, address, service, method string, body []byte) {
	req, err := rawRequest(r, b, body)
	if err != nil {
		writeError(w, 400, "invalid HTTP metadata")
		return
	}
	out := new(rawhttp.RawRsp)
	err = g.callRaw(ctx, address, service, method, req, out)
	status := out.GetStatus()
	w.errorSource, w.errorCode = status.GetSource(), status.GetCode()
	if errors.Is(ctx.Err(), context.DeadlineExceeded) || errors.Is(err, context.DeadlineExceeded) {
		writeError(w, 504, "upstream request timed out")
		return
	}
	var remote *rpc.RemoteError
	if err != nil && (!errors.As(err, &remote) || w.errorCode == 0 || remote.Code != w.errorCode || remote.Source != w.errorSource) {
		writeError(w, 503, "upstream unavailable")
		return
	}
	h, ok := rawResponseHeaders(b, out)
	if !ok {
		writeError(w, 502, "invalid upstream response")
		return
	}
	if b.monitor {
		if out.HttpCode == 401 || out.HttpCode == 403 || out.HttpCode == 429 || out.HttpCode == 503 {
			writeError(w, int(out.HttpCode), "monitor access rejected")
			return
		}
		if !validIdentity(ctx, h, out.HttpCode) {
			writeError(w, 502, "invalid monitor response")
			return
		}
	}
	for key, values := range h {
		w.Header()[key] = values
	}
	w.WriteHeader(int(out.HttpCode))
	if len(out.Body) > 0 && r.Method != http.MethodHead {
		_, _ = w.Write(out.Body)
	}
}
