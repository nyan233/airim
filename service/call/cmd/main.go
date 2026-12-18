package main

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	service "github.com/nyan233/airim/service/call"
)

func main() {
	rpc.Main(service.ServiceName, func(ctx context.Context) error {
		s, err := service.NewFromEnv(ctx)
		if err != nil {
			return err
		}
		defer s.Close()
		go s.Run(ctx)
		return service.Serve(ctx, s)
	})
}
