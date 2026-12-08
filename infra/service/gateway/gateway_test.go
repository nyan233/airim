package main

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/nameserver/client/pb"
)

func TestGatewayForwardsOneRawJSONArgument(t *testing.T) {
	const body = `{"value":18446744073709551614}`
	calls := 0
	g, err := newGateway("storage/ApplyUpload", func(_ context.Context, req *pb.DiscoverRequest) (*pb.DiscoverResponse, error) {
		if req.Service != "storage" {
			t.Fatalf("discover service %q", req.Service)
		}
		return &pb.DiscoverResponse{Nodes: []*pb.Node{{Address: "storage:5538"}}}, nil
	}, func(_ context.Context, addr, service, method string, data []byte) ([]byte, error) {
		calls++
		if addr != "storage:5538" || service != "storage" || method != "ApplyUpload" || string(data) != body {
			t.Fatalf("proxy: %q %q %q %s", addr, service, method, data)
		}
		return data, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	cases := []struct {
		method string
		path   string
		body   string
		status int
	}{
		{http.MethodGet, "/api/storage/ApplyUpload", body, http.StatusMethodNotAllowed},
		{http.MethodPost, "/api/database/Raw", body, http.StatusNotFound},
		{http.MethodPost, "/api/storage/ApplyUpload", `{"value":}`, http.StatusBadRequest},
		{http.MethodPost, "/api/storage/ApplyUpload", body, http.StatusOK},
	}
	for _, tc := range cases {
		response := httptest.NewRecorder()
		g.ServeHTTP(response, httptest.NewRequest(tc.method, tc.path, strings.NewReader(tc.body)))
		if response.Code != tc.status || (tc.status == http.StatusOK && response.Body.String() != body) {
			t.Fatalf("%s %s: got %d %s, want %d", tc.method, tc.path, response.Code, response.Body, tc.status)
		}
		if response.Header().Get("Content-Type") != "application/json" {
			t.Fatalf("response content-type: %q", response.Header().Get("Content-Type"))
		}
	}
	if calls != 1 {
		t.Fatalf("upstream called %d times", calls)
	}
}

func TestGatewayPropagatesRequestID(t *testing.T) {
	const requestID = "test-request-id"
	var forwarded rpc.Headers
	g, err := newGateway("storage/ApplyUpload", func(_ context.Context, _ *pb.DiscoverRequest) (*pb.DiscoverResponse, error) {
		return &pb.DiscoverResponse{Nodes: []*pb.Node{{Address: "storage:5538"}}}, nil
	}, func(ctx context.Context, _, _, _ string, data []byte) ([]byte, error) {
		forwarded = rpc.HeadersFromContext(ctx)
		return data, nil
	})
	if err != nil {
		t.Fatal(err)
	}
	request := httptest.NewRequest(http.MethodPost, "/api/storage/ApplyUpload", strings.NewReader(`{"size":5}`))
	request.Header.Set("X-Request-ID", requestID)
	response := httptest.NewRecorder()
	g.ServeHTTP(response, request)
	if response.Code != http.StatusOK {
		t.Fatalf("status = %d, body = %s", response.Code, response.Body)
	}
	if response.Header().Get("X-Request-ID") != requestID {
		t.Fatalf("missing response request ID")
	}
	if forwarded.FromService != "gateway" || forwarded.ReqID != requestID || forwarded.CallID == 0 || forwarded.CallFromID != 0 {
		t.Fatalf("forwarded headers = %+v", forwarded)
	}
}
