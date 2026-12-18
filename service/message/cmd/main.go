package main

import (
	"context"
	"flag"

	"github.com/nyan233/airim/infra/rpc"
	service "github.com/nyan233/airim/service/message"
)

func main() {
	migrate := flag.Bool("migrate", false, "copy legacy message tables into the message database and exit")
	flag.Parse()
	rpc.Main(service.ServiceName, func(ctx context.Context) error {
		if *migrate {
			return service.MigrateLegacy(ctx)
		}
		server, err := service.NewFromEnv(ctx)
		if err != nil {
			return err
		}
		defer server.Close()
		server.StartDelivery(ctx)
		return service.Serve(ctx, server)
	})
}
