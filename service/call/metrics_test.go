package call

import (
	"strings"
	"testing"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/service/call/client/pb"
)

func TestRelayMetricsSnapshot(t *testing.T) {
	ctx := metrics.WithRegistry(t.Context())
	s, tick := fixture(t)
	s.registerMetrics(ctx)
	for key, ids := range map[string][]string{
		activeKey:  {"private-a", "private-b", "private-c"},
		directKey:  {"private-a"},
		relayedKey: {"private-b"},
	} {
		for _, id := range ids {
			if err := s.kv.Do(ctx, s.kv.B().Zadd().Key(key).ScoreMember().ScoreMember(float64(s.now().UnixMilli()+60000), id).Build()).Error(); err != nil {
				t.Fatal(err)
			}
		}
	}
	for _, n := range []*pb.RelayNode{
		{Name: "turn/edge", State: "applied", AppliedVersion: 12, Allocations: 4, RxBytesPerSecond: 125000, TxBytesPerSecond: 35000},
		{Name: "turn/other", State: "failed", Allocations: 8},
		{Name: "call/legacy", State: "applied"},
	} {
		if err := s.recordRelayNode(ctx, n); err != nil {
			t.Fatal(err)
		}
	}
	sample := func() {
		t.Helper()
		snapshot := s.readSnapshot(ctx)
		if snapshot == nil {
			t.Fatal("no usage snapshot")
		}
		s.stats.latest.Store(snapshot)
	}
	scrape := func() string {
		t.Helper()
		text, err := metrics.Text(metrics.Registry(ctx))
		if err != nil {
			t.Fatal(err)
		}
		return string(text)
	}
	sample()
	// A scrape must not make any more Valkey calls.
	kv := s.kv
	s.kv = nil
	text := scrape()
	s.kv = kv
	for _, want := range []string{
		"airim_call_active_calls 3",
		`airim_call_active_calls_by_path{path="direct"} 1`,
		`airim_call_active_calls_by_path{path="relay"} 1`,
		`airim_call_active_calls_by_path{path="unknown"} 1`,
		`airim_call_relay_allocations{node="edge"} 4`,
		`airim_call_relay_bytes_per_second{direction="receive",node="edge"} 125000`,
		`airim_call_relay_bytes_per_second{direction="send",node="edge"} 35000`,
		`airim_call_relay_node_config_version{node="edge"} 12`,
		`airim_call_relay_node_state{node="other",state="failed"} 1`,
		"airim_call_relay_config_version 0",
	} {
		if !strings.Contains(text, want+"\n") {
			t.Errorf("missing series %q", want)
		}
	}
	if strings.Contains(text, "private-") || strings.Contains(text, "legacy") || strings.Contains(text, `airim_call_relay_allocations{node="other"}`) {
		t.Fatal("snapshot exposed private labels or stale usage")
	}
	tick(21000)
	text = scrape()
	if strings.Contains(text, "airim_call_active_calls ") || !strings.Contains(text, "airim_call_metrics_last_success_timestamp_seconds ") {
		t.Fatal("stale snapshot exposed as current")
	}
	sample()
	text = scrape()
	if !strings.Contains(text, `node="edge",state="offline"`) || strings.Contains(text, "airim_call_relay_bytes_per_second") {
		t.Fatal("offline rate still reported")
	}
	tick(100000)
	sample()
	text = scrape()
	if strings.Contains(text, `node="edge"`) || !strings.Contains(text, "airim_call_active_calls 0\n") {
		t.Fatal("expired calls or nodes still visible")
	}
}
