package main

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"os"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/sokv"
	sokvsql "github.com/nyan233/sokv/sql"
)

func run(ctx context.Context) (err error) {
	root := os.Getenv("AIRIM_DATA_DIR")
	if root == "" {
		root = "./data"
	}
	idleTimeout := 30 * time.Second
	if raw := os.Getenv("AIRIM_DATABASE_TX_IDLE_TIMEOUT"); raw != "" {
		idleTimeout, err = time.ParseDuration(raw)
		if err != nil || idleTimeout <= 0 {
			return fmt.Errorf("invalid AIRIM_DATABASE_TX_IDLE_TIMEOUT %q", raw)
		}
	}
	if err := os.MkdirAll(root, 0o750); err != nil {
		return err
	}
	config := sokv.Config{RootDir: root, Name: "database"}
	kv, err := sokv.Open(config)
	if err != nil {
		return err
	}
	defer func() { err = errors.Join(err, kv.Close()) }()
	db := sql.OpenDB(sokvsql.NewConnector(kv))
	defer func() { err = errors.Join(err, db.Close()) }()
	if err := db.PingContext(ctx); err != nil {
		return err
	}
	server := newServer(db, config.Name, idleTimeout)
	metrics.Register(ctx,
		metrics.Gauge("database_open_transactions", "Active explicit SQL transactions.", func() float64 {
			server.mu.Lock()
			defer server.mu.Unlock()
			return float64(len(server.transactions))
		}),
		metrics.Gauge("database_sql_connections_in_use", "SQL connections in use.", func() float64 { return float64(db.Stats().InUse) }),
		metrics.Counter("database_sql_connection_waits_total", "Times SQL waited for a connection.", func() float64 { return float64(db.Stats().WaitCount) }),
	)
	defer func() { err = errors.Join(err, server.closeTransactions()) }()
	return serve(ctx, server)
}

func main() {
	rpc.Main(ServiceName, run)
}
