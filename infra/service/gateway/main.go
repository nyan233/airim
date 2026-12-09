package main

import (
	"context"
	"errors"
	"net"
	"net/http"
	"os"
	"strconv"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	nameserver "github.com/nyan233/airim/infra/service/nameserver/client"
)

// ServiceName identifies the HTTP gateway, which has no protobuf service.
var ServiceName = "gateway"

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
	proxy, err := newGateway(os.Getenv("AIRIM_GATEWAY_METHODS"), nameserver.NewClient(nsAddr).Discover, rpc.CallJSON)
	if err != nil {
		return err
	}
	proxy.registerMetrics(ctx)
	var handler http.Handler = proxy
	if os.Getenv("AIRIM_GATEWAY_METRICS") == "1" {
		handler = proxy.monitoredHandler(ctx)
	}
	if directory := os.Getenv("AIRIM_GATEWAY_ADMINWEB_DIR"); directory != "" {
		handler, err = withAdminWeb(handler, os.DirFS(directory))
		if err != nil {
			return err
		}
	}
	server := &http.Server{
		Addr:              net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), strconv.Itoa(port)),
		Handler:           handler,
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       10 * time.Second,
		WriteTimeout:      30 * time.Second,
		IdleTimeout:       time.Minute,
	}
	errs := make(chan error, 1)
	go func() { errs <- server.ListenAndServe() }()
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
