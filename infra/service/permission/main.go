package main

import (
	"context"
	"fmt"
	"os"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
)

func main() {
	rpc.Main(ServiceName, func(ctx context.Context) error {
		store := &databaseStore{orm: db.NewORM(os.Getenv("AIRIM_DATABASE_ADDR"))}
		if err := store.initialize(ctx); err != nil {
			return fmt.Errorf("initialize permission schema: %w", err)
		}
		server := &Server{store: store}
		metrics.Register(ctx,
			metrics.Counter("permission_checks_denied_total", "Successful checks with at least one denied permission.", func() float64 { return float64(server.deniedChecks.Load()) }),
			metrics.Counter("permission_checks_allowed_total", "Successful checks with all permissions granted.", func() float64 { return float64(server.allowedChecks.Load()) }),
		)
		return rpc.ServeWithLifecycle(ctx, ServiceName, &rpcMethods{server: server}, rpc.Lifecycle{
			Registered:       func() { server.ready.Store(true) },
			BeforeUnregister: func() { server.ready.Store(false) },
		}, "gateway")
	})
}
