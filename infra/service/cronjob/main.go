package main

import (
	"context"
	"errors"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/master"
	"github.com/nyan233/airim/infra/rpc"
)

func main() { rpc.Main(ServiceName, run) }

func run(ctx context.Context) error {
	orm, err := db.Open(ctx)
	if err != nil {
		return err
	}
	defer orm.Close()
	s := &Server{db: orm, now: time.Now}
	if err = s.migrate(ctx); err != nil {
		return err
	}
	if err = s.ensureMaintenance(ctx); err != nil {
		return err
	}
	jobs, stop := context.WithCancel(ctx)
	defer stop()
	var done chan error
	err = rpc.ServeWithLifecycle(ctx, ServiceName, &rpcMethods{server: s}, rpc.Lifecycle{
		Ready: func() {
			done = make(chan error, 1)
			go func() { done <- master.Run(jobs, ServiceName, "scheduler", s.lead) }()
		},
		BeforeDrain: stop,
	}, "gateway")
	stop()
	if done != nil {
		if e := <-done; !errors.Is(e, context.Canceled) {
			err = errors.Join(err, e)
		}
	}
	return err
}
