package main

import (
	"context"
	"errors"
	"net/http"
	"strconv"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/prometheus/client_golang/prometheus"
)

// Each server owns one set of collectors. User-supplied paths, operation IDs,
// object names, credentials and error strings never become labels.
type storageMetrics struct {
	httpRequests, originRequests, transitions, failures *prometheus.CounterVec
	httpLatency, originLatency                          *prometheus.HistogramVec
	downloadBytes, interrupted                          prometheus.Counter
	downloads                                           prometheus.Gauge
	backlog, lastSuccess                                *prometheus.GaugeVec
}

func newStorageMetrics() *storageMetrics {
	counter := func(name, help string, labels ...string) *prometheus.CounterVec {
		return prometheus.NewCounterVec(prometheus.CounterOpts{Namespace: "airim", Subsystem: "storage", Name: name, Help: help}, labels)
	}
	histogram := func(name, help string, labels ...string) *prometheus.HistogramVec {
		return prometheus.NewHistogramVec(prometheus.HistogramOpts{Namespace: "airim", Subsystem: "storage", Name: name, Help: help,
			Buckets: []float64{.001, .005, .01, .025, .05, .1, .25, .5, 1, 2.5, 5, 10, 30, 60, 120}}, labels)
	}
	m := &storageMetrics{
		httpRequests:   counter("http_requests_total", "File endpoint HTTP responses by operation and status.", "operation", "status"),
		httpLatency:    histogram("http_request_duration_seconds", "File endpoint duration including body transfer.", "operation"),
		originRequests: counter("origin_requests_total", "S3 HTTP attempts including retries and configuration probes.", "provider", "operation", "status"),
		originLatency:  histogram("origin_request_duration_seconds", "Time to S3 response headers or transport error per attempt.", "provider", "operation"),
		transitions:    counter("tasks_total", "Durable upload state transitions and completed cleanups.", "scope", "event"),
		failures:       counter("job_errors_total", "Failed storage worker operations, excluding revision contention.", "job"),
		downloadBytes:  prometheus.NewCounter(prometheus.CounterOpts{Name: "airim_storage_download_bytes_total", Help: "Object payload bytes written to GET responses including ranges."}),
		interrupted:    prometheus.NewCounter(prometheus.CounterOpts{Name: "airim_storage_download_interruptions_total", Help: "GET streams that failed after response headers were sent."}),
		downloads:      prometheus.NewGauge(prometheus.GaugeOpts{Name: "airim_storage_downloads_in_flight", Help: "Active GET and HEAD handlers."}),
		backlog:        prometheus.NewGaugeVec(prometheus.GaugeOpts{Name: "airim_storage_backlog", Help: "Shared queue size at the last successful sample. Use max across replicas."}, []string{"queue"}),
		lastSuccess:    prometheus.NewGaugeVec(prometheus.GaugeOpts{Name: "airim_storage_last_success_timestamp_seconds", Help: "Unix timestamp of the last completed worker pass or backlog sample."}, []string{"job"}),
	}
	for _, scope := range []string{"im", "admin"} {
		for _, event := range []string{"confirmed", "expired", "deleted", "cleaned"} {
			m.transitions.WithLabelValues(scope, event)
		}
	}
	for _, job := range []string{"expire", "repair", "advance", "outbox", "sample"} {
		m.failures.WithLabelValues(job)
	}
	return m
}

func (s *Server) registerMetrics(ctx context.Context) {
	m := s.stats
	metrics.Register(ctx, m.httpRequests, m.originRequests, m.transitions, m.failures, m.httpLatency, m.originLatency,
		m.downloadBytes, m.interrupted, m.downloads, m.backlog, m.lastSuccess,
		metrics.Gauge("storage_uploads_in_flight", "Active authorized PUT handlers.", func() float64 { return float64(s.uploadsInFlight.Load()) }),
		metrics.Counter("storage_upload_bytes_total", "Bytes accepted in durable part receipts, including later expired uploads.", func() float64 { return float64(s.uploadBytes.Load()) }),
		metrics.Gauge("storage_config_version", "Applied object storage configuration version.", func() float64 { return float64(s.snapshot().Version) }))
}

type fileResponse struct {
	http.ResponseWriter
	status int
}

func (w *fileResponse) Unwrap() http.ResponseWriter { return w.ResponseWriter }
func (w *fileResponse) WriteHeader(status int) {
	if w.status == 0 {
		w.status = status
	}
	w.ResponseWriter.WriteHeader(status)
}
func (w *fileResponse) Write(data []byte) (int, error) {
	if w.status == 0 {
		w.WriteHeader(http.StatusOK)
	}
	return w.ResponseWriter.Write(data)
}
func (m *storageMetrics) observeHTTP(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		op := "other"
		switch r.Method {
		case http.MethodPut:
			op = "put"
		case http.MethodHead:
			op = "head"
		case http.MethodGet:
			op = "get"
			if r.Header.Get("Range") != "" {
				op = "range"
			}
		}
		out := &fileResponse{ResponseWriter: w}
		next.ServeHTTP(out, r)
		if out.status == 0 {
			out.status = http.StatusOK
		}
		m.httpRequests.WithLabelValues(op, strconv.Itoa(out.status)).Inc()
		m.httpLatency.WithLabelValues(op).Observe(time.Since(start).Seconds())
	})
}

// Measure each actual HTTP attempt, including SDK retries. A HEAD 404 during
// multipart assembly is expected and is kept distinct from transport errors.
type originTransport struct {
	next     http.RoundTripper
	provider string
	stats    *storageMetrics
}

func (t originTransport) RoundTrip(req *http.Request) (*http.Response, error) {
	op := req.Method
	q := req.URL.Query()
	if q.Has("uploads") {
		op = "start"
	} else if q.Has("uploadId") {
		switch op {
		case "PUT":
			op = "part"
		case "POST":
			op = "complete"
		case "DELETE":
			op = "abort"
		case "GET":
			op = "list"
		}
	}
	start := time.Now()
	resp, err := t.next.RoundTrip(req)
	status := "transport"
	if err == nil {
		status = strconv.Itoa(resp.StatusCode)
	}
	t.stats.originRequests.WithLabelValues(t.provider, op, status).Inc()
	t.stats.originLatency.WithLabelValues(t.provider, op).Observe(time.Since(start).Seconds())
	return resp, err
}

func (m *storageMetrics) job(name string, err error) {
	if err == nil {
		m.lastSuccess.WithLabelValues(name).SetToCurrentTime()
	} else if !errors.Is(err, context.Canceled) {
		m.failures.WithLabelValues(name).Inc()
	}
}

// Read only the partial indexes and the notification queue, never object
// contents or manifests. Nothing on the Prometheus scrape path does I/O.
func (m *storageMetrics) sample(ctx context.Context, p postgres) error {
	ctx, cancel := context.WithTimeout(ctx, 3*time.Second)
	defer cancel()
	now := time.Now().Unix()
	rows, e := p.db.QueryRaw(ctx, `SELECT
 (SELECT count(*) FROM storage_uploads WHERE status='uploading' AND uploaded_bytes<expected_bytes AND upload_deadline<=?),
 (SELECT count(*) FROM storage_uploads WHERE next_check_at>0 AND next_check_at<=?),
 (SELECT count(*) FROM storage_upload_outbox)`, now, now)
	if e != nil {
		return e
	}
	for i, name := range []string{"expired", "due", "outbox"} {
		m.backlog.WithLabelValues(name).Set(float64(rows.Rows[0].Values[i].GetIntegerValue()))
	}
	return nil
}
func (m *storageMetrics) watchBacklog(ctx context.Context, p postgres) {
	timer := time.NewTicker(time.Minute)
	defer timer.Stop()
	for ctx.Err() == nil {
		m.job("sample", m.sample(ctx, p))
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
	}
}
