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
	nameserver "github.com/nyan233/airim/infra/service/nameserver/client"
	"golang.org/x/sync/errgroup"
)

func main() {
	rpc.Main(ServiceName, run)
}

func run(ctx context.Context) error {
	port, err := rpc.Port(ServiceName, "http")
	if err != nil {
		return err
	}
	nsAddr, err := rpc.Addr("nameserver", "rpc")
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
	limiter, err := newValkeyLimiter(valkeyAddress, os.Getenv("AIRIM_GATEWAY_VALKEY_PASSWORD"))
	if err != nil {
		return err
	}
	defer limiter.client.Close()
	proxy, err := newGateway(os.Getenv("AIRIM_GATEWAY_METHODS"), catalog, limiter, nameserver.NewClient(nsAddr).Discover, rpc.CallJSON)
	if err != nil {
		return err
	}
	proxy.trustedProxies, err = parseTrustedProxies(os.Getenv("AIRIM_GATEWAY_TRUSTED_PROXY_CIDRS"))
	if err != nil {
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
