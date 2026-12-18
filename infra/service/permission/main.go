package main

import (
	"context"
	"fmt"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
)

func main() {
	rpc.Main(ServiceName, func(ctx context.Context) error {
		orm, err := db.Open(ctx)
		if err != nil {
			return err
		}
		defer orm.Close()
		store := &databaseStore{orm: orm}
		if err := store.initialize(ctx); err != nil {
			return fmt.Errorf("initialize permission schema: %w", err)
		}
		server := &Server{store: store}
		metrics.Register(ctx,
			metrics.Counter("permission_checks_denied_total", "Successful checks with at least one denied permission.", func() float64 { return float64(server.deniedChecks.Load()) }),
			metrics.Counter("permission_checks_allowed_total", "Successful checks with all permissions granted.", func() float64 { return float64(server.allowedChecks.Load()) }),
		)
		return rpc.ServeWithLifecycle(ctx, ServiceName, &rpcMethods{server: server}, rpc.Lifecycle{
			Ready:       func() { server.ready.Store(true) },
			BeforeDrain: func() { server.ready.Store(false) },
		}, "gateway")
	})
}
