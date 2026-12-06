package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"regexp"
	"strings"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/service/nameserver/client/pb"
	jsoncodec "github.com/nyan233/jjs-go"
)

const maxRequestBody = 1 << 20

var methodPath = regexp.MustCompile(`^[a-zA-Z_][a-zA-Z0-9_-]*/[a-zA-Z_][a-zA-Z0-9_]*$`)

type gateway struct {
	methods  map[string]struct{}
	discover func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error)
	call     func(context.Context, string, string, string, []byte) ([]byte, error)
	next     atomic.Uint64
}

func newGateway(methods string, discover func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error), call func(context.Context, string, string, string, []byte) ([]byte, error)) (*gateway, error) {
	g := &gateway{methods: make(map[string]struct{}), discover: discover, call: call}
	if strings.TrimSpace(methods) == "" {
		return g, nil
	}
	for _, method := range strings.Split(methods, ",") {
		method := strings.TrimSpace(method)
		if !methodPath.MatchString(method) || method == "database/Raw" {
			return nil, fmt.Errorf("invalid gateway method %q", method)
		}
		g.methods[method] = struct{}{}
	}
	return g, nil
}

func (g *gateway) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	route, ok := strings.CutPrefix(r.URL.Path, "/api/")
	_, allowed := g.methods[route]
	if !ok || !allowed {
		writeError(w, http.StatusNotFound, "route not found")
		return
	}
	if r.Method != http.MethodPost {
		w.Header().Set("Allow", http.MethodPost)
		writeError(w, http.StatusMethodNotAllowed, "method must be POST")
		return
	}
	body, err := io.ReadAll(http.MaxBytesReader(w, r.Body, maxRequestBody))
	if err != nil {
		var limitErr *http.MaxBytesError
		if errors.As(err, &limitErr) {
			writeError(w, http.StatusRequestEntityTooLarge, "request body is too large")
			return
		}
		writeError(w, http.StatusBadRequest, "could not read request body")
		return
	}
	if !json.Valid(body) {
		writeError(w, http.StatusBadRequest, "request body must be valid JSON")
		return
	}
	service, method, _ := strings.Cut(route, "/")
	ctx, cancel := context.WithTimeout(r.Context(), 10*time.Second)
	defer cancel()
	result, err := g.discover(ctx, &pb.DiscoverRequest{Service: service})
	if err != nil || len(result.GetNodes()) == 0 {
		writeError(w, http.StatusServiceUnavailable, "no service node available")
		return
	}
	index := (g.next.Add(1) - 1) % uint64(len(result.Nodes))
	response, err := g.call(ctx, result.Nodes[index].GetAddress(), service, method, body)
	if errors.Is(ctx.Err(), context.DeadlineExceeded) {
		writeError(w, http.StatusGatewayTimeout, "upstream request timed out")
		return
	}
	if err != nil || !json.Valid(response) {
		writeError(w, http.StatusBadGateway, "upstream request failed")
		return
	}
	w.Header().Set("Content-Type", "application/json")
	_, _ = w.Write(response)
}

func writeError(w http.ResponseWriter, status int, message string) {
	body, err := jsoncodec.Marshal(struct {
		Error string `json:"error"`
	}{Error: message})
	if err != nil {
		body = []byte(`{"error":"gateway error"}`)
		status = http.StatusInternalServerError
	}
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_, _ = w.Write(body)
}
