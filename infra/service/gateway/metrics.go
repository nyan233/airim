package main

import (
	"bytes"
	"context"
	"net/http"
	"strconv"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	dhttp "github.com/nyan233/ddio/http"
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

func (g *gateway) monitoredHandler(ctx context.Context) dhttp.Handler {
	registry := metrics.Registry(ctx)
	if registry == nil {
		return g.handle
	}
	return func(c *dhttp.Ctx) {
		path, _, _ := bytes.Cut(c.Target(), []byte("?"))
		if string(path) != "/metrics" || (string(c.Method()) != http.MethodGet && string(c.Method()) != http.MethodHead) {
			g.handle(c)
			return
		}
		data, err := metrics.Text(registry)
		if err != nil {
			_ = c.Reply(http.StatusInternalServerError, "text/plain; charset=utf-8", []byte("cannot gather metrics\n"))
			return
		}
		_ = c.Reply(http.StatusOK, metrics.ContentType, data)
	}
}
