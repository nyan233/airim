package main

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	service "github.com/nyan233/airim/service/group"
)

func main() {
	rpc.Main(service.ServiceName, func(ctx context.Context) error {
		server, err := service.NewFromEnv(ctx)
		if err != nil {
			return err
		}
		defer server.Close()
		ctx, cancel := context.WithCancel(ctx)
		defer cancel()
		go server.RefreshSubscriptions(ctx)
		go server.BackfillCards(ctx)
		go server.NotifyProfiles(ctx)
		return service.Serve(ctx, server)
	})
}
