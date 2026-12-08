package main

import (
	"context"
	"errors"
	"net"
	"net/http"
	"os"
	"strconv"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
)

func main() {
	rpc.Main(ServiceName, run)
}

func run(ctx context.Context) error {
	port, err := rpc.Port(ServiceName, "http")
	if err != nil {
		return err
	}
	dir := os.Getenv("AIRIM_DATA_DIR")
	if dir == "" {
		dir = "data/storage"
	}
	publicURL := os.Getenv("AIRIM_STORAGE_PUBLIC_URL")
	if publicURL == "" {
		publicURL = "http://127.0.0.1:" + strconv.Itoa(port)
	}
	storage, err := newServer(dir, publicURL, os.Getenv("AIRIM_STORAGE_APPLY_TOKEN"))
	if err != nil {
		return err
	}
	metrics.Register(ctx,
		metrics.Gauge("storage_uploads_in_flight", "Uploads holding an upload channel.", func() float64 { return float64(storage.uploadsInFlight.Load()) }),
		metrics.Counter("storage_upload_bytes_total", "Bytes committed as new objects.", func() float64 { return float64(storage.uploadBytes.Load()) }),
	)
	listener, err := net.Listen("tcp", net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), strconv.Itoa(port)))
	if err != nil {
		return err
	}
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	server := &http.Server{
		Handler:           storage.routes(),
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       uploadLifetime,
		IdleTimeout:       30 * time.Second,
	}
	results := make(chan error, 2)
	go func() {
		err := server.Serve(listener)
		if errors.Is(err, http.ErrServerClosed) {
			err = nil
		}
		results <- err
	}()
	go func() { results <- serve(ctx, storage) }()

	pending := 2
	select {
	case <-ctx.Done():
	case err = <-results:
		pending--
		cancel()
	}
	shutdownCtx, stop := context.WithTimeout(context.Background(), 5*time.Second)
	defer stop()
	if shutdownErr := server.Shutdown(shutdownCtx); shutdownErr != nil {
		err = errors.Join(err, shutdownErr, server.Close())
	}
	for range pending {
		err = errors.Join(err, <-results)
	}
	return err
}
