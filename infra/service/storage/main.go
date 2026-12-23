package main

import (
	"context"
	"errors"
	"net"
	"net/http"
	"os"
	"strconv"
	"time"

	"github.com/nyan233/airim/infra/config"
	"github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/filetransfer"
	"github.com/nyan233/airim/infra/rpc"
	mq "github.com/nyan233/airim/infra/service/mq/client"
)

func main() {
	rpc.Main(ServiceName, run)
}

func run(ctx context.Context) error {
	port, err := rpc.Port(ServiceName, "http")
	if err != nil {
		return err
	}
	publicURL := os.Getenv("AIRIM_STORAGE_PUBLIC_URL")
	if publicURL == "" {
		publicURL = "http://127.0.0.1:" + strconv.Itoa(port)
	}
	env, err := filetransfer.Envelope("AIRIM_STORAGE_KEY")
	if err != nil {
		return err
	}
	apply, err := filetransfer.Secret("AIRIM_STORAGE_APPLY_TOKEN")
	if err != nil {
		return err
	}
	admin, err := filetransfer.Secret("AIRIM_STORAGE_ADMIN_TOKEN")
	if err != nil {
		return err
	}
	db, err := database.Open(ctx)
	if err != nil {
		return err
	}
	defer db.Close()
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	repo := newPostgres(db, mq.NewClient(os.Getenv("AIRIM_MQ_ADDR")))
	if err = repo.init(ctx); err != nil {
		return err
	}
	storage, err := newServer(repo, publicURL, apply, admin, env)
	if err != nil {
		return err
	}
	cfg, err := config.NewJsonConfig[ObjectStorageConfig](ctx, ServiceName, "object_storage", config.Options[ObjectStorageConfig]{Validate: func(c ObjectStorageConfig) error { return c.validate(env) }})
	if err != nil {
		return err
	}
	storage.snapshot = cfg.Load
	storage.registerMetrics(ctx)
	go storage.repairUploads(ctx)
	go repo.outbox(ctx, storage.stats)
	go storage.stats.watchBacklog(ctx, repo)
	listener, err := net.Listen("tcp", net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), strconv.Itoa(port)))
	if err != nil {
		return err
	}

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
