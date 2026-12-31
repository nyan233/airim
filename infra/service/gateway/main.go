package main

import (
	"context"
	"log/slog"
	"net"
	"os"
	"runtime"
	"strconv"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	metakv "github.com/nyan233/airim/infra/service/metakv/client"
	"github.com/nyan233/airim/infra/session"
	"github.com/nyan233/ddio"
	dhttp "github.com/nyan233/ddio/http"
	"golang.org/x/sync/errgroup"
)

func main() {
	rpc.Main(ServiceName, run)
}

func run(ctx context.Context) error {
	if err := rpc.CheckIdentityKey(); err != nil {
		return err
	}
	port, err := rpc.Port(ServiceName, "http")
	if err != nil {
		return err
	}
	kvAddress, err := rpc.Addr("metakv", "rpc")
	if err != nil {
		return err
	}
	catalog := &catalog{kv: metakv.NewClient(kvAddress)}
	valkeyAddress := os.Getenv("AIRIM_GATEWAY_VALKEY_ADDR")
	if valkeyAddress == "" {
		valkeyAddress = "valkey:6379"
	}
	valkeyPassword := os.Getenv("AIRIM_GATEWAY_VALKEY_PASSWORD")
	limiter, err := newValkeyLimiter(valkeyAddress, valkeyPassword)
	if err != nil {
		return err
	}
	defer limiter.client.Close()
	proxy, err := newGateway(os.Getenv("AIRIM_GATEWAY_METHODS"), catalog, limiter, rpc.Discover, rpc.CallJSON)
	if err != nil {
		return err
	}
	// By default both lookups use the limiter's connection pool.
	sessions := limiter.client
	if addr := os.Getenv("AIRIM_SESSION_VALKEY_ADDR"); addr != "" && (addr != valkeyAddress || os.Getenv("AIRIM_SESSION_VALKEY_PASSWORD") != valkeyPassword) {
		sessions, err = session.Open()
		if err != nil {
			return err
		}
		defer sessions.Close()
	}
	proxy.getSession = func(ctx context.Context, id string) (*session.Session, error) {
		return session.Get(ctx, sessions, id)
	}
	proxy.trustedProxies, err = parseTrustedProxies(os.Getenv("AIRIM_GATEWAY_TRUSTED_PROXY_CIDRS"))
	if err != nil {
		return err
	}
	proxy.publicEndpoints, err = parsePublicEndpoints(os.Getenv("AIRIM_GATEWAY_PUBLIC_ENDPOINTS"))
	if err != nil {
		return err
	}
	if err := proxy.configureHTTP(); err != nil {
		return err
	}
	proxy.registerMetrics(ctx)
	handler := proxy.handle
	if os.Getenv("AIRIM_GATEWAY_METRICS") == "1" {
		handler = proxy.monitoredHandler(ctx)
	}
	addr := net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), strconv.Itoa(port))
	group, serveCtx := errgroup.WithContext(ctx)
	group.Go(func() error { return serve(serveCtx, &Server{catalog: catalog}) })
	group.Go(func() error { return serveHTTP(serveCtx, addr, handler) })
	group.Go(func() error {
		catalog.refresh(serveCtx)
		return nil
	})
	return group.Wait()
}

func (c *catalog) refresh(ctx context.Context) {
	ticker := time.NewTicker(catalogPoll)
	defer ticker.Stop()
	for {
		callCtx, cancel := context.WithTimeout(ctx, catalogPoll)
		_, err := c.transact(callCtx, nil)
		cancel()
		if err != nil && ctx.Err() == nil {
			slog.WarnContext(ctx, "refresh gateway route catalog", "error", err)
		}
		select {
		case <-ticker.C:
		case <-ctx.Done():
			return
		}
	}
}

// ddio.Stop closes active sockets. Stop admitting work first so an in-flight
// RPC can finish before the HTTP transport and the Valkey clients go away.
type drainingHandler struct {
	handler dhttp.Handler
	mu      sync.Mutex
	active  int
	drained chan struct{}
}

func (h *drainingHandler) handle(c *dhttp.Ctx) {
	h.mu.Lock()
	if h.drained != nil {
		h.mu.Unlock()
		_ = c.Reply(503, "application/json", []byte(`{"error":"gateway is shutting down"}`))
		return
	}
	h.active++
	h.mu.Unlock()
	defer func() {
		h.mu.Lock()
		h.active--
		if h.drained != nil && h.active == 0 {
			close(h.drained)
		}
		h.mu.Unlock()
	}()
	h.handler(c)
}

func (h *drainingHandler) drain() {
	h.mu.Lock()
	h.drained = make(chan struct{})
	active := h.active
	h.mu.Unlock()
	if active > 0 {
		select {
		case <-h.drained:
		case <-time.After(15 * time.Second):
		}
	}
}

func listenHTTP(addr string, handler dhttp.Handler) (*dhttp.Server, error) {
	return dhttp.NewServer(dhttp.ServerConfig{
		// ddio/http dispatches each local request in its own goroutine.
		// v0.3.1 limits EpollOneShot to the incompatible OnData worker mode.
		Engine: ddio.EngineConfig{
			MultiAddr: []string{addr},
			Reactors:  max(1, runtime.NumCPU()/2),
		},
		Handler:        handler,
		MaxHeaderBytes: 64 << 10,
		// Keep one overflow byte for the gateway's JSON 413 response.
		// Larger bodies are rejected by ddio before dispatch.
		MaxBodyBytes:   maxRequestBody + 1,
		RequestTimeout: 30 * time.Second,
		IdleTimeout:    time.Minute,
	})
}

func serveHTTP(ctx context.Context, addr string, handler dhttp.Handler) error {
	h := &drainingHandler{handler: handler}
	server, err := listenHTTP(addr, h.handle)
	if err != nil {
		return err
	}
	stop := context.AfterFunc(ctx, func() {
		h.drain()
		server.Stop()
	})
	defer stop()
	return server.Wait()
}
