package main

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"regexp"
	"strconv"
	"strings"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/nameserver/client/pb"
	jsoncodec "github.com/nyan233/jjs-go"
)

const maxRequestBody = 1 << 20

var (
	methodPath       = regexp.MustCompile(`^[a-zA-Z_][a-zA-Z0-9_-]*/[a-zA-Z_][a-zA-Z0-9_]*$`)
	requestIDPattern = regexp.MustCompile(`^[A-Za-z0-9._-]{8,128}$`)
)

type gateway struct {
	methods  map[string]struct{}
	discover func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error)
	call     func(context.Context, string, string, string, []byte) ([]byte, error)
	next     atomic.Uint64
	metrics  *gatewayMetrics
}

func newGateway(methods string, discover func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error), call func(context.Context, string, string, string, []byte) ([]byte, error)) (*gateway, error) {
	g := &gateway{methods: make(map[string]struct{}), discover: discover, call: call}
	if strings.TrimSpace(methods) == "" {
		return g, nil
	}
	for _, method := range strings.Split(methods, ",") {
		method := strings.TrimSpace(method)
		if !methodPath.MatchString(method) || method == "database/Raw" || method == "prometheus/Metrics" {
			return nil, fmt.Errorf("invalid gateway method %q", method)
		}
		g.methods[method] = struct{}{}
	}
	return g, nil
}

func (g *gateway) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	started := time.Now()
	responder := &statusWriter{ResponseWriter: w}
	requestID := requestID(r)
	responder.Header().Set("X-Request-ID", requestID)
	ctx, err := rpc.StartRootCall(r.Context(), ServiceName, requestID)
	if err != nil {
		slog.ErrorContext(r.Context(), "start gateway trace", "req_id", requestID, "error", err)
		writeError(responder, http.StatusInternalServerError, "could not start request")
		return
	}

	service, method := "", ""
	metricRoute := "unmatched"
	var logErr error
	defer func() {
		g.metrics.observe(metricRoute, responder.statusCode(), time.Since(started))
		attrs := []any{
			"module", "http",
			"http_method", r.Method,
			"http_path", r.URL.Path,
			"http_status", responder.statusCode(),
			"duration_ms", float64(time.Since(started)) / float64(time.Millisecond),
			"remote_addr", r.RemoteAddr,
		}
		if service != "" {
			attrs = append(attrs, "downstream_service", service)
		}
		if logErr != nil {
			attrs = append(attrs, "error", logErr.Error())
		}
		slog.InfoContext(ctx, "http", attrs...)
	}()

	route, ok := strings.CutPrefix(r.URL.Path, "/api/")
	_, allowed := g.methods[route]
	if !ok || !allowed {
		writeError(responder, http.StatusNotFound, "route not found")
		return
	}
	metricRoute = route
	if r.Method != http.MethodPost {
		responder.Header().Set("Allow", http.MethodPost)
		writeError(responder, http.StatusMethodNotAllowed, "method must be POST")
		return
	}
	service, method, _ = strings.Cut(route, "/")
	body, err := io.ReadAll(http.MaxBytesReader(responder, r.Body, maxRequestBody))
	if err != nil {
		var limitErr *http.MaxBytesError
		if errors.As(err, &limitErr) {
			writeError(responder, http.StatusRequestEntityTooLarge, "request body is too large")
			return
		}
		writeError(responder, http.StatusBadRequest, "could not read request body")
		return
	}
	if !json.Valid(body) {
		writeError(responder, http.StatusBadRequest, "request body must be valid JSON")
		return
	}
	callCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	result, err := g.discover(callCtx, &pb.DiscoverRequest{Service: service})
	if err != nil || len(result.GetNodes()) == 0 {
		logErr = errors.New("no service node available")
		if err != nil {
			logErr = fmt.Errorf("discover %s: %w", service, err)
		}
		writeError(responder, http.StatusServiceUnavailable, "no service node available")
		return
	}
	index := (g.next.Add(1) - 1) % uint64(len(result.Nodes))
	response, err := g.call(callCtx, result.Nodes[index].GetAddress(), service, method, body)
	if errors.Is(callCtx.Err(), context.DeadlineExceeded) {
		logErr = callCtx.Err()
		writeError(responder, http.StatusGatewayTimeout, "upstream request timed out")
		return
	}
	if err != nil || !json.Valid(response) {
		logErr = err
		if logErr == nil {
			logErr = errors.New("upstream returned invalid JSON")
		}
		writeError(responder, http.StatusBadGateway, "upstream request failed")
		return
	}
	responder.Header().Set("Content-Type", "application/json")
	_, _ = responder.Write(response)
}

// statusWriter records the status code for the access log while delegating to
// the real ResponseWriter.
type statusWriter struct {
	http.ResponseWriter
	status int
}

func (w *statusWriter) WriteHeader(status int) {
	if w.status == 0 {
		w.status = status
	}
	w.ResponseWriter.WriteHeader(status)
}

func (w *statusWriter) Write(body []byte) (int, error) {
	if w.status == 0 {
		w.status = http.StatusOK
	}
	return w.ResponseWriter.Write(body)
}

func (w *statusWriter) statusCode() int {
	if w.status == 0 {
		return http.StatusOK
	}
	return w.status
}

// requestID reuses a well-formed inbound X-Request-ID, or generates one so a
// single HTTP request can be correlated with all downstream RPC logs.
func requestID(r *http.Request) string {
	if value := r.Header.Get("X-Request-ID"); requestIDPattern.MatchString(value) {
		return value
	}
	var buffer [16]byte
	if _, err := rand.Read(buffer[:]); err == nil {
		return hex.EncodeToString(buffer[:])
	}
	return strconv.FormatInt(time.Now().UnixNano(), 16)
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
