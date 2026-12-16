package rpc

import (
	"context"
	"errors"
	"net"
	"sync/atomic"
	"testing"
	"time"

	"github.com/nyan233/littlerpc/core/middle/ns"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

func TestDNSStorageRefresh(t *testing.T) {
	t.Setenv("AIRIM_DISCOVERY_MODE", "swarm")
	t.Setenv("AIRIM_MQTT_HOST", "airim_mqtt")
	e, err := newDNSService("mqtt")
	if err != nil {
		t.Fatal(err)
	}
	var problem error
	records := []string{"10.0.0.2", "10.0.0.1", "10.0.0.2"}
	s := newDNSStorage(func(ctx context.Context, host string) ([]string, error) {
		if host != "tasks.airim_mqtt" {
			t.Fatalf("unexpected DNS host %q", host)
		}
		if _, ok := ctx.Deadline(); !ok {
			t.Fatal("unbounded query")
		}
		return records, problem
	})
	defer s.cancel()
	s.services.Store("mqtt", e)
	pb := ns.NewNameServer(ns.Config{Storage: s, Scheme: ns.SchemeRandom})
	json := ns.NewNameServer(ns.Config{Storage: s, Scheme: ns.SchemeRandom})
	var updates int
	s.SetUpdateCallback(func(key string, version int, nodes []ns.Node) {
		updates++
		if key != "mqtt" || version != updates {
			t.Fatal(key, version)
		}
	})
	if err := s.SetNodeList("mqtt", 100, nil); err == nil {
		t.Fatal("accepted write")
	}
	s.refresh(e)
	_, got, err := s.GetNodeList("mqtt")
	if err != nil || len(got) != 2 || got[0].Addr != "10.0.0.1:16711" {
		t.Fatal(got, err)
	}
	pick := func(client *ns.NameServer) string {
		t.Helper()
		addr, err := s.callAddress(t.Context(), "mqtt")
		if err != nil {
			t.Fatal(err)
		}
		if addr != "" {
			return addr
		}
		peer, err := client.GetNode("mqtt.Publish")
		if err != nil {
			t.Fatal(err)
		}
		return peer.Addr
	}
	for _, client := range []*ns.NameServer{pb, json} {
		seen := map[string]bool{}
		for range 128 {
			seen[pick(client)] = true
		}
		if len(seen) != 2 {
			t.Fatal("expected both replicas", seen)
		}
	}
	records = []string{"10.0.0.2", "10.0.0.1"}
	s.refresh(e)
	problem = &net.DNSError{IsTimeout: true}
	s.refresh(e)
	if updates != 1 {
		t.Fatal("churn from reorder or transient failure")
	}
	records, problem = []string{"10.0.0.3"}, nil
	s.refresh(e)
	for _, client := range []*ns.NameServer{pb, json} {
		if got := pick(client); got != "10.0.0.3:16711" {
			t.Fatal("stale peer", got)
		}
	}
	problem = &net.DNSError{IsNotFound: true}
	s.refresh(e)
	if _, err := s.callAddress(t.Context(), "mqtt"); !errors.Is(err, ErrNoNodes) {
		t.Fatal(err)
	}
	records, problem = []string{"fd00::1"}, nil
	s.refresh(e)
	if got := pick(pb); got != "[fd00::1]:16711" || updates != 4 {
		t.Fatal(got, updates)
	}
	expired := *e.current.Load()
	expired.validUntil = time.Now().Add(-time.Minute)
	e.current.Store(&expired)
	problem = &net.DNSError{IsTimeout: true}
	s.refresh(e)
	if _, err := s.callAddress(t.Context(), "mqtt"); !errors.Is(err, problem) {
		t.Fatal(err)
	}
}

func TestDNSConcurrentFirstCall(t *testing.T) {
	t.Setenv("AIRIM_DISCOVERY_MODE", "swarm")
	var queries atomic.Int32
	s := newDNSStorage(func(ctx context.Context, _ string) ([]string, error) {
		queries.Add(1)
		return []string{"10.0.0.1"}, nil
	})
	defer s.cancel()
	const clients = 32
	start := make(chan struct{})
	results := make(chan *dnsService, clients)
	for range clients {
		go func() {
			<-start
			entry, err := s.lookup(t.Context(), "mqtt")
			if err != nil {
				t.Error(err)
			}
			results <- entry
		}()
	}
	close(start)
	first := <-results
	for range clients - 1 {
		if got := <-results; got != first {
			t.Error("concurrent callers got different watchers")
		}
	}
	if first == nil || queries.Load() != 1 {
		t.Fatalf("queries=%d", queries.Load())
	}
}

func TestDNSLazyColdStart(t *testing.T) {
	t.Setenv("AIRIM_DISCOVERY_MODE", "swarm")
	var queries atomic.Int32
	release := make(chan struct{})
	s := newDNSStorage(func(ctx context.Context, _ string) ([]string, error) {
		queries.Add(1)
		select {
		case <-release:
			return []string{"10.0.0.1"}, nil
		case <-ctx.Done():
			return nil, ctx.Err()
		}
	})
	defer s.cancel()
	if err := s.Start(); err != nil || queries.Load() != 0 {
		t.Fatal(err)
	}
	ctx, cancel := context.WithCancel(t.Context())
	cancel()
	if _, err := s.lookup(ctx, "mqtt"); !errors.Is(err, context.Canceled) {
		t.Fatal(err)
	}
	close(release)
	for range 100 {
		if _, nodes, err := s.GetNodeList("mqtt"); err != nil || len(nodes) != 1 {
			t.Fatal(nodes, err)
		}
	}
	if queries.Load() != 1 {
		t.Fatalf("queries=%d", queries.Load())
	}
}

func TestNodeIdentityRequiresCorrectService(t *testing.T) {
	ctx, addr := startLoopback(t, &loopbackRPC{})
	id := new(wrapperspb.StringValue)
	if err := Call(ctx, addr, nodeService, "Identity", wrapperspb.String("loopback"), id); err != nil || id.Value != "loopback-id" {
		t.Fatal(err, id)
	}
	if err := Call(ctx, addr, nodeService, "Identity", wrapperspb.String("other"), id); err == nil {
		t.Fatal("accepted another service's address")
	}
}
