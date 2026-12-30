package call

import (
	"context"
	"strings"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/service/call/client/pb"
	"github.com/prometheus/client_golang/prometheus"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

const staleAfter = 20 * time.Second

// One bounded read per interval, independent of the number of scrapers.
// Call counts and node reports are shared by all call replicas.
var readUsage = valkey.NewLuaScript(`
local result={}
for i=1,3 do
 redis.call("ZREMRANGEBYSCORE",KEYS[i],"-inf",ARGV[1])
 result[i]=redis.call("ZCARD",KEYS[i])
end
redis.call("ZREMRANGEBYSCORE",KEYS[4],"-inf",ARGV[2])
for _,key in ipairs(redis.call("ZRANGE",KEYS[4],-64,-1)) do
 local data=redis.call("GET",key)
 if data then table.insert(result,data) end
end
return result`)

type callSnapshot struct {
	at                      time.Time
	active, direct, relayed int64
	nodes                   []*pb.RelayNode
}

type callMetrics struct {
	now                        func() time.Time
	latest                     atomic.Pointer[callSnapshot]
	sampleErrors, reportErrors atomic.Uint64
}

func (s *Server) registerMetrics(ctx context.Context) {
	m := &s.stats
	m.now = s.now
	metrics.Register(ctx, m,
		metrics.Gauge("call_relay_config_version", "Relay policy version loaded by this call replica.", func() float64 { _, v := s.policy(); return float64(v) }),
		metrics.Counter("call_metrics_sample_errors_total", "Failed call and relay usage samples.", func() float64 { return float64(m.sampleErrors.Load()) }),
		metrics.Counter("call_relay_report_errors_total", "Failed writes of authenticated relay reports.", func() float64 { return float64(m.reportErrors.Load()) }),
	)
}

func (s *Server) readSnapshot(ctx context.Context) *callSnapshot {
	now := s.now()
	data, err := readUsage.Exec(ctx, s.kv, []string{activeKey, directKey, relayedKey, nodesKey},
		[]string{num(now.UnixMilli()), num(now.Add(-2 * time.Minute).UnixMilli())}).ToArray()
	if err != nil || len(data) < 3 {
		return nil
	}
	snap := &callSnapshot{at: now}
	for i, count := range []*int64{&snap.active, &snap.direct, &snap.relayed} {
		if *count, err = data[i].AsInt64(); err != nil {
			return nil
		}
	}
	for _, item := range data[3:] {
		raw, err := item.ToString()
		n := new(pb.RelayNode)
		if err != nil || proto.Unmarshal([]byte(raw), n) != nil {
			return nil
		}
		// Ignore former call/<hostname> heartbeats during rolling upgrades.
		if strings.HasPrefix(n.Name, "turn/") {
			n.Name = strings.TrimPrefix(n.Name, "turn/")
			snap.nodes = append(snap.nodes, n)
		}
	}
	return snap
}

func (s *Server) sampleMetrics(ctx context.Context) {
	ticker := time.NewTicker(5 * time.Second)
	defer ticker.Stop()
	for {
		job, cancel := context.WithTimeout(ctx, 2*time.Second)
		snap := s.readSnapshot(job)
		cancel()
		if snap != nil {
			s.stats.latest.Store(snap)
		} else {
			s.stats.sampleErrors.Add(1)
		}
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
		}
	}
}

var (
	sampleTimestamp  = prometheus.NewDesc("airim_call_metrics_last_success_timestamp_seconds", "Last successful shared usage snapshot.", nil, nil)
	activeCalls      = prometheus.NewDesc("airim_call_active_calls", "Active calls, including recovery after first connection.", nil, nil)
	pathCalls        = prometheus.NewDesc("airim_call_active_calls_by_path", "Active calls by reported media path.", []string{"path"}, nil)
	relayState       = prometheus.NewDesc("airim_call_relay_node_state", "Current relay agent state.", []string{"node", "state"}, nil)
	relayVersion     = prometheus.NewDesc("airim_call_relay_node_config_version", "Last policy version verified against coturn.", []string{"node"}, nil)
	relayTimestamp   = prometheus.NewDesc("airim_call_relay_last_report_timestamp_seconds", "Time of the last authenticated node report.", []string{"node"}, nil)
	relayAllocations = prometheus.NewDesc("airim_call_relay_allocations", "Current TURN allocations.", []string{"node"}, nil)
	relayRate        = prometheus.NewDesc("airim_call_relay_bytes_per_second", "Sum of reported TURN session rates in bytes per second.", []string{"node", "direction"}, nil)
)

func (*callMetrics) Describe(ch chan<- *prometheus.Desc) {
	for _, d := range []*prometheus.Desc{sampleTimestamp, activeCalls, pathCalls, relayState, relayVersion, relayTimestamp, relayAllocations, relayRate} {
		ch <- d
	}
}

func (m *callMetrics) Collect(ch chan<- prometheus.Metric) {
	snap := m.latest.Load()
	if snap == nil {
		return
	}
	gauge := func(d *prometheus.Desc, v float64, labels ...string) {
		ch <- prometheus.MustNewConstMetric(d, prometheus.GaugeValue, v, labels...)
	}
	gauge(sampleTimestamp, float64(snap.at.Unix()))
	now := m.now()
	if now.Sub(snap.at) > staleAfter {
		return
	}
	gauge(activeCalls, float64(snap.active))
	gauge(pathCalls, float64(snap.direct), "direct")
	gauge(pathCalls, float64(snap.relayed), "relay")
	gauge(pathCalls, float64(snap.active-snap.direct-snap.relayed), "unknown")
	for _, n := range snap.nodes {
		state := n.State
		if now.Sub(time.UnixMilli(n.ObservedAtMs)) > staleAfter {
			state = "offline"
		}
		gauge(relayState, 1, n.Name, state)
		gauge(relayTimestamp, float64(n.ObservedAtMs)/1000, n.Name)
		gauge(relayVersion, float64(n.AppliedVersion), n.Name)
		if state == "offline" || state == "failed" || state == "starting" {
			continue
		}
		gauge(relayAllocations, float64(n.Allocations), n.Name)
		gauge(relayRate, float64(n.RxBytesPerSecond), n.Name, "receive")
		gauge(relayRate, float64(n.TxBytesPerSecond), n.Name, "send")
	}
}
