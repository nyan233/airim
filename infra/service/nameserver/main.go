package main

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	metakv "github.com/nyan233/airim/infra/service/metakv/client"
)

func main() {
	rpc.Main(func(ctx context.Context) error {
		addr, err := rpc.Addr("metakv", "rpc")
		if err != nil {
			return err
		}
		server := &Server{kv: metakv.NewClient(addr)}
		return serve(ctx, server)
	})
}
