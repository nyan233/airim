// Package metrics provides one Prometheus registry per service process.
package metrics

import (
	"context"

	"github.com/prometheus/client_golang/prometheus"
)

type registryKey struct{}

func WithRegistry(ctx context.Context) context.Context {
	registry := prometheus.NewRegistry()
	registry.MustRegister(prometheus.NewGoCollector(), prometheus.NewProcessCollector(prometheus.ProcessCollectorOpts{}))
	return context.WithValue(ctx, registryKey{}, registry)
}

func Registry(ctx context.Context) *prometheus.Registry {
	registry, _ := ctx.Value(registryKey{}).(*prometheus.Registry)
	return registry
}

// Register adds service-specific collectors when running under rpc.Main.
func Register(ctx context.Context, collectors ...prometheus.Collector) {
	if registry := Registry(ctx); registry != nil {
		registry.MustRegister(collectors...)
	}
}

// Gauge samples an in-memory value at scrape time. The callback must not do
// network or disk I/O and must be safe to call concurrently.
func Gauge(name, help string, read func() float64) prometheus.Collector {
	return prometheus.NewGaugeFunc(prometheus.GaugeOpts{Name: "airim_" + name, Help: help}, read)
}

func Counter(name, help string, read func() float64) prometheus.Collector {
	return prometheus.NewCounterFunc(prometheus.CounterOpts{Name: "airim_" + name, Help: help}, read)
}

func Bool(value bool) float64 {
	if value {
		return 1
	}
	return 0
}
