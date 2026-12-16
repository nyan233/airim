package client

import (
	"context"
	"errors"
	"math/rand/v2"
	"time"
)

// Transact runs operations in a single transaction. Callbacks for write
// transactions may run again after an explicit conflict. Keep mutations in
// the transaction and publish external effects after commit.
func (o *ORM) Transact(ctx context.Context, readOnly bool, run func(*Tx) error) error {
	if readOnly {
		return o.transactOnce(ctx, true, run)
	}
	return retryConflict(ctx, func() error { return o.transactOnce(ctx, false, run) })
}

func retryConflict(ctx context.Context, run func() error) error {
	for attempt := 0; ; attempt++ {
		err := run()
		if !errors.Is(err, ErrTransactionConflict) || attempt >= 17 {
			return err
		}
		delay := time.Millisecond << min(attempt+1, 7)
		timer := time.NewTimer(delay/2 + rand.N(delay/2))
		select {
		case <-timer.C:
		case <-ctx.Done():
			timer.Stop()
			return ctx.Err()
		}
	}
}

func (o *ORM) transactOnce(ctx context.Context, readOnly bool, run func(*Tx) error) error {
	tx, err := o.begin(ctx, readOnly)
	if err != nil {
		return err
	}
	committed := false
	defer func() {
		if !committed {
			cleanup, cancel := context.WithTimeout(context.WithoutCancel(ctx), time.Second)
			defer cancel()
			_ = tx.Rollback(cleanup)
		}
	}()
	if err := run(tx); err != nil {
		return err
	}
	err = tx.Commit(ctx)
	committed = err == nil
	return err
}

// Migrate applies idempotent schema statements during service startup.
// Replicas may start concurrently while existing nodes are writing. Retry
// only the conflicting statement, never an unknown commit outcome.
func (o *ORM) Migrate(ctx context.Context, statements ...string) error {
	for _, statement := range statements {
		if err := retryConflict(ctx, func() error {
			_, err := o.Raw(ctx, statement)
			return err
		}); err != nil {
			return err
		}
	}
	return nil
}
