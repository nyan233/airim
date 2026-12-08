package main

import (
	"context"
	"net/http"
	"strconv"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/prometheus/client_golang/prometheus"
)

type gatewayMetrics struct {
	calls   *prometheus.CounterVec
	latency *prometheus.HistogramVec
}

func (g *gateway) registerMetrics(ctx context.Context) {
	g.metrics = &gatewayMetrics{
		calls:   prometheus.NewCounterVec(prometheus.CounterOpts{Name: "airim_gateway_requests_total", Help: "Gateway HTTP requests."}, []string{"route", "status"}),
		latency: prometheus.NewHistogramVec(prometheus.HistogramOpts{Name: "airim_gateway_request_duration_seconds", Help: "Gateway HTTP request duration."}, []string{"route"}),
	}
	metrics.Register(ctx, g.metrics.calls, g.metrics.latency)
}

func (m *gatewayMetrics) observe(route string, status int, duration time.Duration) {
	if m != nil {
		m.calls.WithLabelValues(route, strconv.Itoa(status)).Inc()
		m.latency.WithLabelValues(route).Observe(duration.Seconds())
	}
}

func (g *gateway) monitoredHandler(ctx context.Context) http.Handler {
	registry := metrics.Registry(ctx)
	if registry == nil {
		return g
	}
	mux := http.NewServeMux()
	mux.HandleFunc("GET /metrics", func(w http.ResponseWriter, _ *http.Request) {
		data, err := metrics.Text(registry)
		if err != nil {
			http.Error(w, "cannot gather metrics", http.StatusInternalServerError)
			return
		}
		w.Header().Set("Content-Type", metrics.ContentType)
		_, _ = w.Write(data)
	})
	mux.Handle("/", g)
	return mux
}
