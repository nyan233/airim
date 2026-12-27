package main

import (
	"io"
	"net/http"
	"time"

	"github.com/nyan233/airim/infra/internal/httpentry"
	"github.com/nyan233/ddio"
	dhttp "github.com/nyan233/ddio/http"
)

func listenSites(addr string, s *sites) (*dhttp.Server, error) {
	return dhttp.NewServer(dhttp.ServerConfig{
		Engine:      ddio.EngineConfig{MultiAddr: []string{addr}},
		IdleTimeout: time.Minute,
		Handler: func(c *dhttp.Ctx) {
			r, err := httpentry.Request(c)
			if err != nil {
				_ = c.Reply(http.StatusBadRequest, "", nil)
				return
			}
			w := &siteWriter{ctx: c, header: make(http.Header)}
			s.ServeHTTP(w, r)
			if w.writer == nil && w.err == nil {
				w.WriteHeader(http.StatusOK)
			}
		},
	})
}

// Keep ServeContent's conditional and range handling. Stream its writes so a
// large asset never needs to be read into a second response-sized buffer.
type siteWriter struct {
	ctx    *dhttp.Ctx
	header http.Header
	writer io.Writer
	err    error
}

func (w *siteWriter) Header() http.Header { return w.header }

func (w *siteWriter) WriteHeader(code int) {
	if w.writer != nil || w.err != nil {
		return
	}
	if w.err = httpentry.AddHeaders(w.ctx, w.header); w.err != nil {
		return
	}
	contentType := w.header.Get("Content-Type")
	switch code {
	case http.StatusNoContent, http.StatusResetContent, http.StatusNotModified:
		w.writer = io.Discard
		w.err = w.ctx.Reply(code, contentType, nil)
	default:
		w.writer, w.err = w.ctx.Stream(code, contentType)
	}
}

func (w *siteWriter) Write(p []byte) (int, error) {
	if w.writer == nil {
		w.WriteHeader(http.StatusOK)
	}
	if w.err != nil {
		return 0, w.err
	}
	return w.writer.Write(p)
}
