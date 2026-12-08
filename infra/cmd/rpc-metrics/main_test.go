package main

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/nyan233/airim/infra/service/nameserver/client/pb"
)

func TestExporterKeepsEachDiscoveredNodeSeparate(t *testing.T) {
	failed := false
	e := &exporter{
		services: []string{"user"},
		discover: func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error) {
			if failed {
				return nil, errors.New("nameserver is down")
			}
			return &pb.DiscoverResponse{Nodes: []*pb.Node{
				{NodeId: "first", Address: "user-a:8132"},
				{NodeId: "second", Address: "user-b:8132"},
			}}, nil
		},
		fetch: func(_ context.Context, addr string) ([]byte, error) {
			if addr == "user-b:8132" {
				return nil, errors.New("RPC is down")
			}
			if addr != "user-a:8132" {
				t.Fatalf("called unexpected RPC address %s", addr)
			}
			return []byte("airim_rpc_in_flight 0\n"), nil
		},
	}
	w := httptest.NewRecorder()
	e.targets(w, httptest.NewRequest(http.MethodGet, "/targets", nil))
	var groups []targetGroup
	if err := json.Unmarshal(w.Body.Bytes(), &groups); err != nil {
		t.Fatal(err)
	}
	if len(groups) != 2 || groups[0].Labels["__param_target"] != "user/first" || groups[1].Labels["instance"] != "second" {
		t.Fatalf("target groups = %+v", groups)
	}
	failed = true
	w = httptest.NewRecorder()
	e.targets(w, httptest.NewRequest(http.MethodGet, "/targets", nil))
	if w.Code != http.StatusServiceUnavailable {
		t.Fatalf("failed discovery returned %d", w.Code)
	}
	for id, status := range map[string]int{
		"user/first": http.StatusOK, "user/second": http.StatusBadGateway, "localhost:1234": http.StatusNotFound,
	} {
		w = httptest.NewRecorder()
		e.probe(w, httptest.NewRequest(http.MethodGet, "/probe?target="+id, nil))
		if w.Code != status {
			t.Fatalf("probe %q returned %d, want %d", id, w.Code, status)
		}
	}
}
