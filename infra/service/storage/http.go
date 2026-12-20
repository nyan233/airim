package main

import (
	"context"
	"crypto/hmac"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"
)

func (s *Server) routes() http.Handler {
	mux := http.NewServeMux()
	base := s.publicURL.EscapedPath()
	mux.HandleFunc("PUT "+base+"/uploads/{id}/{part}", s.upload)
	mux.HandleFunc("GET "+base+"/{prefix}/{name}", s.download)
	return s.stats.observeHTTP(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if !strings.EqualFold(r.Host, s.publicURL.Host) || r.URL.RawQuery != "" || r.URL.ForceQuery || r.URL.RawPath != "" || r.Header.Get("Cookie") != "" {
			http.NotFound(w, r)
			return
		}
		if origin := r.Header.Get("Origin"); origin != "" {
			for _, allowed := range strings.Split(os.Getenv("AIRIM_STORAGE_ORIGINS"), ",") {
				if origin == strings.TrimSpace(allowed) {
					w.Header().Set("Access-Control-Allow-Origin", origin)
					w.Header().Set("Vary", "Origin")
					w.Header().Set("Access-Control-Allow-Methods", "PUT, GET, HEAD")
					w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type, Range")
					w.Header().Set("Access-Control-Expose-Headers", "Content-Range")
					if r.Method == "OPTIONS" {
						w.WriteHeader(204)
						return
					}
					break
				}
			}
		}
		mux.ServeHTTP(w, r)
	}))
}
func (s *Server) upload(w http.ResponseWriter, r *http.Request) {
	id := r.PathValue("id")
	n, e := strconv.ParseInt(r.PathValue("part"), 10, 32)
	auth := r.Header.Get("Authorization")
	exp, _, _ := strings.Cut(strings.TrimPrefix(auth, "Bearer "), ".")
	until, err := strconv.ParseInt(exp, 10, 64)
	if e != nil || n < 1 || fmt.Sprint(n) != r.PathValue("part") || err != nil || len(r.Header.Values("Authorization")) != 1 || len(id) != 32 || !strings.HasPrefix(auth, "Bearer ") {
		http.Error(w, "forbidden", 403)
		return
	}
	m, e := s.repo.find(r.Context(), id, "")
	if e != nil {
		http.Error(w, "storage unavailable", 503)
		return
	}
	if m == nil || !hmac.Equal([]byte(auth), []byte(s.header(m, int32(n), until))) {
		http.Error(w, "forbidden", 403)
		return
	}
	if s.now().Unix() >= min(until, m.Deadline) {
		http.Error(w, "upload expired", 410)
		return
	}
	if m.State != "uploading" || m.Pending != nil || m.receipt(int32(n)) != nil {
		http.Error(w, "upload changed", 409)
		return
	}
	size := m.length(int32(n))
	if size <= 0 || r.ContentLength >= 0 && r.ContentLength != size {
		http.Error(w, "invalid size", 400)
		return
	}
	s.uploadsInFlight.Add(1)
	defer s.uploadsInFlight.Add(-1)
	_ = http.NewResponseController(w).SetReadDeadline(time.Unix(min(m.Deadline, until), 0))
	data, e := io.ReadAll(io.LimitReader(r.Body, size+1))
	received := s.now().Unix()
	if received >= min(m.Deadline, until) {
		http.Error(w, "upload expired", 410)
		return
	}
	if e != nil || int64(len(data)) != size {
		http.Error(w, "invalid body", 400)
		return
	}
	ctx, cancel := context.WithTimeout(context.WithoutCancel(r.Context()), 100*time.Second)
	defer cancel()
	e = s.write(ctx, m, int32(n), data, received)
	switch {
	case errors.Is(e, errChanged):
		http.Error(w, "upload changed", 409)
	case errors.Is(e, errExpired):
		http.Error(w, "upload expired", 410)
	case e != nil:
		http.Error(w, "storage unavailable", 503)
	default:
		w.WriteHeader(http.StatusCreated)
	}
}
func byteRange(v string, size int64) (int64, int64, error) {
	if v == "" {
		return 0, size - 1, nil
	}
	start, end, ok := strings.Cut(strings.TrimPrefix(v, "bytes="), "-")
	if !ok || !strings.HasPrefix(v, "bytes=") {
		return 0, 0, errLength
	}
	first, last := int64(0), size-1
	if end != "" {
		n, e := strconv.ParseInt(end, 10, 64)
		if e != nil || n < 0 {
			return 0, 0, errLength
		}
		if start == "" {
			first = max(0, size-n)
		} else {
			last = min(n, last)
		}
	}
	if start != "" {
		n, e := strconv.ParseInt(start, 10, 64)
		if e != nil || n < 0 {
			return 0, 0, errLength
		}
		first = n
	}
	if first > last || start == "" && end == "" {
		return 0, 0, errLength
	}
	return first, last, nil
}
func (s *Server) download(w http.ResponseWriter, r *http.Request) {
	s.stats.downloads.Inc()
	defer s.stats.downloads.Dec()
	id, ok := strings.CutSuffix(r.PathValue("name"), ".file")
	if !ok {
		http.NotFound(w, r)
		return
	}
	m, e := s.repo.find(r.Context(), id, "")
	if e != nil {
		http.Error(w, "storage unavailable", 503)
		return
	}
	if m == nil || m.State != "confirmed" || m.prefix() != r.PathValue("prefix") {
		http.NotFound(w, r)
		return
	}
	w.Header().Set("Cache-Control", "no-store")
	if m.private() {
		key, valid := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
		if !valid || len(r.Header.Values("Authorization")) != 1 || !hmac.Equal([]byte(m.Digest), []byte(digest([]byte(key)))) {
			http.Error(w, "forbidden", 403)
			return
		}
	} else if r.Header.Get("Authorization") != "" {
		http.Error(w, "unexpected credential", 403)
		return
	}
	first, last, e := byteRange(r.Header.Get("Range"), m.Expected)
	if e != nil || len(r.Header.Values("Range")) > 1 {
		w.Header().Set("Content-Range", fmt.Sprintf("bytes */%d", m.Expected))
		w.WriteHeader(416)
		return
	}
	status := 200
	span := ""
	if r.Header.Get("Range") != "" {
		span = fmt.Sprintf("bytes=%d-%d", first, last)
		status = 206
	}
	o, e := s.backend(m)
	if e != nil {
		http.Error(w, "storage unavailable", 503)
		return
	}
	var body io.ReadCloser
	if r.Method == "HEAD" {
		n, err := o.head(r.Context(), m.Key)
		if err != nil || n != m.Expected {
			http.Error(w, "storage unavailable", 503)
			return
		}
	} else {
		body, e = o.get(r.Context(), m.Key, span)
		if e != nil {
			http.Error(w, "storage unavailable", 503)
			return
		}
		defer body.Close()
	}
	if status == 206 {
		w.Header().Set("Content-Range", fmt.Sprintf("bytes %d-%d/%d", first, last, m.Expected))
	}
	w.Header().Set("Content-Length", fmt.Sprint(last-first+1))
	w.Header().Set("Accept-Ranges", "bytes")
	w.Header().Set("Content-Type", m.MediaType)
	w.Header().Set("X-Content-Type-Options", "nosniff")
	w.Header().Set("Content-Security-Policy", "default-src 'none'; sandbox")
	if m.Purpose != "thumbnail" {
		w.Header().Set("Content-Disposition", "attachment")
	}
	w.WriteHeader(status)
	if body != nil {
		n, err := io.CopyN(w, body, last-first+1)
		s.stats.downloadBytes.Add(float64(n))
		if err != nil {
			s.stats.interrupted.Inc()
		}
	}
}
