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
	"net/netip"
	"regexp"
	"strconv"
	"strings"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	"github.com/nyan233/airim/infra/service/nameserver/client/pb"
	jsoncodec "github.com/nyan233/jjs-go"
)

const maxRequestBody = 1 << 20

var (
	requestIDPattern = regexp.MustCompile(`^[A-Za-z0-9._-]{8,128}$`)
)

type gateway struct {
	methods        map[string]struct{}
	discover       func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error)
	call           func(context.Context, string, string, string, []byte) ([]byte, error)
	next           atomic.Uint64
	metrics        *gatewayMetrics
	catalog        *catalog
	limiter        requestLimiter
	identities     *identityCache
	trustedProxies []netip.Prefix
}

func newGateway(methods string, catalog *catalog, limiter requestLimiter, discover func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error), call func(context.Context, string, string, string, []byte) ([]byte, error)) (*gateway, error) {
	g := &gateway{
		methods: make(map[string]struct{}), discover: discover, call: call,
		catalog: catalog, limiter: limiter, identities: newIdentityCache(),
	}
	if strings.TrimSpace(methods) == "" {
		return g, nil
	}
	for _, method := range strings.Split(methods, ",") {
		method := strings.TrimSpace(method)
		if !validRoute(method) {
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
	_, selected := g.methods[route]
	if !ok || !validRoute(route) || (len(g.methods) > 0 && !selected) {
		writeError(responder, http.StatusNotFound, "route not found")
		return
	}
	snapshot := g.catalog.cached(started)
	if snapshot == nil {
		writeGatewayStatus(responder, http.StatusServiceUnavailable, gatewaypb.ErrorCode_GATEWAY_LIMITER_UNAVAILABLE, "route catalog unavailable")
		return
	}
	record := snapshot.Routes[route]
	if !record.public() {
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
	body, err = credentialBody(service, record.Spec.Credential, r.Header, body)
	if err != nil {
		writeError(responder, http.StatusBadRequest, "request must be a JSON object with a single session header")
		return
	}
	callCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	domain := service
	if service == "bot" {
		domain = record.Spec.Credential
	}
	subject, err := g.subject(callCtx, snapshot, domain, r, body)
	if err != nil {
		logErr = err
		writeGatewayStatus(responder, http.StatusServiceUnavailable, gatewaypb.ErrorCode_GATEWAY_LIMITER_UNAVAILABLE, "rate limit identity unavailable")
		return
	}
	retry, err := g.limiter.take(callCtx, route, subject, record)
	if err != nil {
		logErr = err
		writeGatewayStatus(responder, http.StatusServiceUnavailable, gatewaypb.ErrorCode_GATEWAY_LIMITER_UNAVAILABLE, "rate limiter unavailable")
		return
	}
	if retry > 0 {
		seconds := (retry + time.Second - 1) / time.Second
		responder.Header().Set("Retry-After", strconv.FormatInt(int64(seconds), 10))
		writeGatewayStatus(responder, http.StatusTooManyRequests, gatewaypb.ErrorCode_GATEWAY_RATE_LIMITED, "rate limit exceeded")
		return
	}
	address, err := g.discoverAddress(callCtx, snapshot, service)
	if err != nil {
		logErr = err
		writeError(responder, http.StatusServiceUnavailable, "no service node available")
		return
	}
	response, err := g.call(callCtx, address, service, method, body)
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

func (g *gateway) discoverAddress(ctx context.Context, snapshot *catalogSnapshot, service string) (string, error) {
	result, err := g.discover(ctx, &pb.DiscoverRequest{Service: service})
	if err != nil {
		return "", fmt.Errorf("discover %s: %w", service, err)
	}
	addresses := make([]string, 0, len(result.GetNodes()))
	now := time.Now()
	for _, node := range result.GetNodes() {
		if node.GetAddress() != "" && snapshot.registered(service, node.GetNodeId(), now) {
			addresses = append(addresses, node.GetAddress())
		}
	}
	if len(addresses) == 0 {
		return "", fmt.Errorf("no live registered node for %s", service)
	}
	index := (g.next.Add(1) - 1) % uint64(len(addresses))
	return addresses[index], nil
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

func writeGatewayStatus(w http.ResponseWriter, status int, code gatewaypb.ErrorCode, message string) {
	body, err := jsoncodec.Marshal(struct {
		Status *gatewaypb.Status `json:"status"`
	}{Status: &gatewaypb.Status{Source: ServiceName, Code: int32(code), Message: message}})
	if err != nil {
		writeError(w, http.StatusInternalServerError, "gateway error")
		return
	}
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_, _ = w.Write(body)
}
