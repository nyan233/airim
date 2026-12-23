package main

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	randv2 "math/rand/v2"
	"net/http"
	"net/netip"
	"regexp"
	"strconv"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	"github.com/nyan233/airim/infra/session"
	jsoncodec "github.com/nyan233/jjs-go"
)

const maxRequestBody = 1 << 20

var (
	requestIDPattern = regexp.MustCompile(`^[A-Za-z0-9._-]{8,128}$`)
)

type gateway struct {
	bindings       map[string]*httpBinding
	monitor        *monitorAccess
	callRaw        rawCaller
	methods        map[string]struct{}
	discover       func(context.Context, string) ([]rpc.Node, error)
	call           func(context.Context, string, string, string, []byte) ([]byte, error)
	metrics        *gatewayMetrics
	catalog        *catalog
	limiter        requestLimiter
	getSession     func(context.Context, string) (*session.Session, error)
	trustedProxies []netip.Prefix
}

func newGateway(methods string, catalog *catalog, limiter requestLimiter, discover func(context.Context, string) ([]rpc.Node, error), call func(context.Context, string, string, string, []byte) ([]byte, error)) (*gateway, error) {
	g := &gateway{
		bindings: make(map[string]*httpBinding), callRaw: rpc.Call,
		methods: make(map[string]struct{}), discover: discover, call: call,
		catalog: catalog, limiter: limiter,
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
	// RPC responses can contain session tokens, file grants and decryption keys.
	responder.Header().Set("Cache-Control", "no-store")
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
		elapsed := time.Since(started)
		g.metrics.observe(metricRoute, responder.statusCode(), elapsed)
		attrs := []any{
			"module", "http",
			"http_method", r.Method,
			"http_path", r.URL.Path,
			"http_status", responder.statusCode(),
			"start_time", started.UTC().Format(time.RFC3339Nano),
			"duration_ms", float64(elapsed) / float64(time.Millisecond),
			"remote_addr", r.RemoteAddr,
		}
		if service != "" {
			attrs = append(attrs, "downstream_service", service)
		}
		if logErr != nil {
			attrs = append(attrs, "error", logErr.Error())
		}
		if responder.errorCode != 0 {
			attrs = append(attrs, "error_source", responder.errorSource, "error_code", responder.errorCode)
		}
		slog.InfoContext(ctx, "http", attrs...)
	}()

	binding := g.bindings[r.URL.Path]
	route, ok := strings.CutPrefix(r.URL.Path, "/api/")
	if binding != nil {
		route, ok = binding.Route, binding.matches(r)
	}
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
	if !record.public() || record.Spec.RawHTTP != (binding != nil) {
		writeError(responder, http.StatusNotFound, "route not found")
		return
	}
	metricRoute = route
	if binding != nil {
		if r.Method != binding.Method {
			responder.Header().Set("Allow", binding.Method)
			writeError(responder, http.StatusMethodNotAllowed, "method not allowed")
			return
		}
	} else if r.Method != http.MethodPost {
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
	if binding == nil && !json.Valid(body) {
		writeError(responder, http.StatusBadRequest, "request body must be valid JSON")
		return
	}
	headers := r.Header
	if binding != nil && binding.monitor {
		if !g.monitor.validCallback(r) || len(body) != 0 {
			writeError(responder, http.StatusForbidden, "untrusted callback")
			return
		}
		headers = make(http.Header)
		headers.Set("ADMIN_SESSION_ID", g.monitor.session(r, started))
	}
	cred, err := readCredential(service, record.Spec.Credential, headers)
	if err != nil {
		writeError(responder, http.StatusBadRequest, "request must be a JSON object with a single session header")
		return
	}
	callCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	subject, principal, err := g.subject(callCtx, r, cred)
	if err != nil {
		logErr = err
		writeGatewayStatus(responder, http.StatusServiceUnavailable, gatewaypb.ErrorCode_GATEWAY_LIMITER_UNAVAILABLE, "rate limit identity unavailable")
		return
	}
	if binding == nil {
		body, err = sessionBody(body)
	}
	if err != nil {
		writeError(responder, http.StatusBadRequest, "request must be a JSON object")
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
	if principal == nil {
		if !record.Spec.AllowAnonymous {
			writeGatewayStatus(responder, http.StatusUnauthorized, gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED, "login required")
			return
		}
	} else {
		actor := rpc.Identity{
			Type: principal.Type, Key: principal.Key, RBACKey: principal.RbacKey,
			Role: principal.Role, DeviceID: principal.DeviceId, AccountVersion: principal.AccountVersion,
		}
		// Keep the digest at the credential owner. IM consumers need only
		// the principal and device, never a reusable token or its digest.
		if service == principal.Type || (service == "bot" && principal.Type == "merchant") {
			sum := sha256.Sum256([]byte(strings.TrimPrefix(cred.token, cred.prefix)))
			actor.SessionHash = hex.EncodeToString(sum[:])
		}
		callCtx = rpc.WithIdentity(callCtx, actor)
	}
	address, err := g.discoverAddress(callCtx, snapshot, service)
	if err != nil {
		logErr = err
		writeError(responder, http.StatusServiceUnavailable, "no service node available")
		return
	}
	if binding != nil {
		g.forwardRaw(callCtx, responder, r, binding, address, service, method, body)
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
	// A successful HTTP exchange can carry an unsuccessful business result.
	if bytes.Contains(response, []byte(`"status"`)) {
		var envelope struct {
			Status *gatewaypb.Status `json:"status"`
		}
		if jsoncodec.Unmarshal(response, &envelope) == nil && envelope.Status != nil {
			responder.errorSource, responder.errorCode = envelope.Status.Source, envelope.Status.Code
		}
	}
	if g.monitor != nil && service == "admin" && responder.errorCode == 0 {
		g.monitor.onResponse(responder, r, method, response, time.Now())
	}
	_, _ = responder.Write(response)
}

func (g *gateway) discoverAddress(ctx context.Context, snapshot *catalogSnapshot, service string) (string, error) {
	result, err := g.discover(ctx, service)
	if err != nil {
		return "", fmt.Errorf("discover %s: %w", service, err)
	}
	addresses := make([]string, 0, len(result))
	now := time.Now()
	for _, node := range result {
		if node.Address != "" && snapshot.registered(service, node.ID, now) {
			addresses = append(addresses, node.Address)
		}
	}
	if len(addresses) == 0 {
		return "", fmt.Errorf("no live registered node for %s", service)
	}
	return addresses[randv2.IntN(len(addresses))], nil
}

// statusWriter records the status code for the access log while delegating to
// the real ResponseWriter.
type statusWriter struct {
	http.ResponseWriter
	status      int
	errorSource string
	errorCode   int32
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

func writeGatewayStatus(w *statusWriter, status int, code gatewaypb.ErrorCode, message string) {
	w.errorSource, w.errorCode = ServiceName, int32(code)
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
