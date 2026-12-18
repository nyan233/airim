package main

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	service "github.com/nyan233/airim/service/timeline"
)

func main() {
	rpc.Main(service.ServiceName, func(ctx context.Context) error {
		server, err := service.NewFromEnv(ctx)
		if err != nil {
			return err
		}
		defer server.Close()
		server.StartDelivery(ctx)
		return service.Serve(ctx, server)
	})
}
