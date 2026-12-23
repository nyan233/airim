package main

import (
	"context"
	"errors"
	"log/slog"
	"net"
	"net/http"
	"os"
	"strconv"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	metakv "github.com/nyan233/airim/infra/service/metakv/client"
	"github.com/nyan233/airim/infra/session"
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
	if err := proxy.configureHTTP(); err != nil {
		return err
	}
	proxy.registerMetrics(ctx)
	var handler http.Handler = proxy
	if os.Getenv("AIRIM_GATEWAY_METRICS") == "1" {
		handler = proxy.monitoredHandler(ctx)
	}
	server := &http.Server{
		Addr:              net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), strconv.Itoa(port)),
		Handler:           handler,
		Protocols:         gatewayProtocols(),
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       10 * time.Second,
		WriteTimeout:      30 * time.Second,
		IdleTimeout:       time.Minute,
	}
	group, serveCtx := errgroup.WithContext(ctx)
	group.Go(func() error { return serve(serveCtx, &Server{catalog: catalog}) })
	group.Go(func() error { return serveHTTP(serveCtx, server) })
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

func serveHTTP(ctx context.Context, server *http.Server) error {
	errs := make(chan error, 1)
	cert, key := os.Getenv("AIRIM_GATEWAY_TLS_CERT"), os.Getenv("AIRIM_GATEWAY_TLS_KEY")
	if (cert == "") != (key == "") {
		return errors.New("both AIRIM_GATEWAY_TLS_CERT and AIRIM_GATEWAY_TLS_KEY are required")
	}
	go func() {
		if cert != "" {
			errs <- server.ListenAndServeTLS(cert, key)
		} else {
			errs <- server.ListenAndServe()
		}
	}()
	select {
	case err := <-errs:
		return err
	case <-ctx.Done():
		drainCtx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
		defer cancel()
		if err := server.Shutdown(drainCtx); err != nil {
			return errors.Join(err, server.Close())
		}
		err := <-errs
		if errors.Is(err, http.ErrServerClosed) {
			return nil
		}
		return err
	}
}
