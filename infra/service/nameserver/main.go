package main

import (
	"context"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	metakv "github.com/nyan233/airim/infra/service/metakv/client"
)

func main() {
	rpc.Main(ServiceName, func(ctx context.Context) error {
		addr, err := rpc.Addr("metakv", "rpc")
		if err != nil {
			return err
		}
		server := &Server{kv: metakv.NewClient(addr)}
		metrics.Register(ctx, metrics.Counter("nameserver_registry_conflicts_total", "Metakv version conflicts while updating service registrations.", func() float64 {
			return float64(server.conflicts.Load())
		}))
		return serve(ctx, server)
	})
}
