package main

import (
	"context"
	"errors"
	"os"

	"github.com/nyan233/airim/infra/rpc"
)

func main() {
	rpc.Main(ServiceName, func(ctx context.Context) (err error) {
		dir := os.Getenv("AIRIM_DATA_DIR")
		if dir == "" {
			dir = "data/metakv"
		}
		server, err := openServer(dir)
		if err != nil {
			return err
		}
		defer func() { err = errors.Join(err, server.db.Close()) }()
		return serve(ctx, server)
	})
}
