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
	for attempt := 0; ; attempt++ {
		err := o.transactOnce(ctx, readOnly, run)
		if readOnly || !errors.Is(err, ErrTransactionConflict) || attempt >= 17 {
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
func (o *ORM) Migrate(ctx context.Context, statements ...string) error {
	for _, statement := range statements {
		if _, err := o.Raw(ctx, statement); err != nil {
			return err
		}
	}
	return nil
}
