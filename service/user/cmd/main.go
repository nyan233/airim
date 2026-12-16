package main

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	service "github.com/nyan233/airim/service/user"
)

func main() {
	rpc.Main(service.ServiceName, func(ctx context.Context) error {
		server, err := service.NewFromEnv(ctx)
		if err != nil {
			return err
		}
		defer server.Close()
		server.StartPolicyDelivery(ctx)
		server.StartPresence(ctx)
		return service.Serve(ctx, server)
	})
}
