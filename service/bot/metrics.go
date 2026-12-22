package bot

import (
	"context"
	"strconv"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/prometheus/client_golang/prometheus"
)

type webhookMetrics struct {
	requests *prometheus.CounterVec
	latency  *prometheus.HistogramVec
	mu       sync.Mutex
	codes    map[string]map[string]bool
}

func newWebhookMetrics(ctx context.Context) *webhookMetrics {
	m := &webhookMetrics{
		requests: prometheus.NewCounterVec(prometheus.CounterOpts{
			Name: "airim_bot_webhook_requests_total", Help: "Merchant webhook POST outcomes by HTTP and application code.",
		}, []string{"merchant_id", "bot_id", "http_code", "data_code", "result"}),
		latency: prometheus.NewHistogramVec(prometheus.HistogramOpts{
			Name: "airim_bot_webhook_duration_seconds", Help: "Time to receive a merchant webhook acknowledgement.",
		}, []string{"merchant_id", "bot_id"}),
		codes: make(map[string]map[string]bool),
	}
	metrics.Register(ctx, m.requests, m.latency)
	return m
}

// Bound the number of time series a merchant can create with arbitrary codes.
func (m *webhookMetrics) dataCode(bot, code string) string {
	if code == "none" || code == "invalid" || code == "0" {
		return code
	}
	m.mu.Lock()
	defer m.mu.Unlock()
	seen := m.codes[bot]
	if seen == nil {
		seen = make(map[string]bool)
		m.codes[bot] = seen
	}
	if !seen[code] && len(seen) >= 64 {
		return "other"
	}
	seen[code] = true
	return code
}

func (m *webhookMetrics) observe(d destination, httpCode int, code, result string, start time.Time) {
	if m == nil {
		return
	}
	merchant := strconv.FormatInt(d.bot.MerchantId, 10)
	m.latency.WithLabelValues(merchant, d.bot.Id).Observe(time.Since(start).Seconds())
	m.requests.WithLabelValues(merchant, d.bot.Id, strconv.Itoa(httpCode), m.dataCode(d.bot.Id, code), result).Inc()
}
