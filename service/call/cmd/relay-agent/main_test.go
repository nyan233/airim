package main

import (
	"context"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/service/call/client/pb"
)

func TestParseCounters(t *testing.T) {
	m := fields("  Default max-bps: 500000 (**)\r\n  current realm max-bps: 0\r\n")
	if m["Default max-bps"] != 500000 || m["current realm max-bps"] != 0 {
		t.Fatal(m)
	}
	r, s := sessionRates("   rate: r=32, s=55, total=87 (bytes per sec)\r\n   rate: r=40, s=66, total=106 (bytes per sec)")
	if r != 72 || s != 121 {
		t.Fatal(r, s)
	}
}

// Run only in an isolated network namespace with disposable coturn.
func TestIsolatedCoturn(t *testing.T) {
	if os.Getenv("AIRIM_TEST_ISOLATED_COTURN") != "1" {
		t.Skip("requires disposable coturn")
	}
	data, err := os.ReadFile(os.Getenv("AIRIM_COTURN_CLI_PASSWORD_FILE"))
	if err != nil {
		t.Fatal(err)
	}
	node := new(pb.RelayNode)
	for i := uint64(1); i <= 2; i++ {
		state := &pb.RelayState{Version: i, Policy: &pb.RelayPolicy{UserQuota: 3, TotalQuota: 16, SessionKbps: 2000 * uint32(i), CapacityKbps: 16000}}
		until := time.Now().Add(30 * time.Second)
		for node.AppliedVersion != i && time.Now().Before(until) {
			if err = reconcile(context.Background(), strings.TrimSpace(string(data)), state, node); err != nil {
				t.Fatal(err)
			}
			if node.State == "applying" {
				time.Sleep(time.Second)
			}
		}
		if node.AppliedVersion != i {
			t.Fatal("realm did not apply quota")
		}
	}
}
