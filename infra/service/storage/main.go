package main

import (
	"context"
	"os"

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
	publicURL := os.Getenv("AIRIM_STORAGE_S3_PUBLIC_URL")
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
	if err = storage.loadSigners(); err != nil {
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
	return serve(ctx, storage)
}
