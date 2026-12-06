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

func main() {
	rpc.Main("gateway", run)
}

func run(ctx context.Context) error {
	port, err := rpc.Port("gateway", "http")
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
	server := &http.Server{
		Addr:              net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), strconv.Itoa(port)),
		Handler:           proxy,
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
