package main

import (
	"context"
	"errors"
	"os"

	"github.com/nyan233/airim/infra/metrics"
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
		metrics.Register(ctx,
			metrics.Gauge("metakv_active_watches", "Active watch streams and waiting unary watches.", func() float64 { return float64(server.watchStreams.Load()) + float64(len(server.watchSlots)) }),
			metrics.Counter("metakv_write_conflicts_total", "Writes rejected by the version check.", func() float64 { return float64(server.writeConflicts.Load()) }),
			metrics.Counter("metakv_watch_busy_total", "Long polls refused for lack of a slot.", func() float64 { return float64(server.watchBusy.Load()) }),
		)
		return serve(ctx, server)
	})
}
