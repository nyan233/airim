package database

import (
	"context"
	"database/sql"
	"errors"
	"math/rand/v2"
	"sync"
	"time"
)

type executor interface {
	QueryRowContext(context.Context, string, ...any) *sql.Row
	ExecContext(context.Context, string, ...any) (sql.Result, error)
	QueryContext(context.Context, string, ...any) (*sql.Rows, error)
}

type Tx struct{ operations }
type transaction struct {
	mu       sync.Mutex
	ctx      context.Context
	readOnly bool
	pool     *sql.DB
	handle   *sql.Tx
	done     bool
}

func (o *ORM) Begin(ctx context.Context) (*Tx, error)         { return o.begin(ctx, false) }
func (o *ORM) BeginReadOnly(ctx context.Context) (*Tx, error) { return o.begin(ctx, true) }
func (o *ORM) begin(ctx context.Context, readOnly bool) (*Tx, error) {
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	tx := &Tx{o.operations}
	tx.tx = &transaction{ctx: ctx, readOnly: readOnly}
	return tx, nil
}

// Start the physical transaction at the first statement. database/sql waits
// for a connection under the caller's deadline and rolls back on cancellation.
func (o operations) run(ctx context.Context, name string, fn func(executor) error) error {
	if err := ctx.Err(); err != nil {
		return err
	}
	if name == "" {
		name = primary
	}
	pool := o.pools[name]
	if pool == nil {
		return errors.New("unknown database")
	}
	tx := o.tx
	if tx == nil {
		return dbError(fn(pool))
	}
	tx.mu.Lock()
	defer tx.mu.Unlock()
	if tx.done {
		return ErrTransactionExpired
	}
	if err := tx.ctx.Err(); err != nil {
		return err
	}
	if tx.pool != nil && tx.pool != pool {
		return errors.New("transaction belongs to another database")
	}
	if tx.handle == nil {
		h, err := pool.BeginTx(tx.ctx, &sql.TxOptions{ReadOnly: tx.readOnly, Isolation: sql.LevelRepeatableRead})
		if err != nil {
			return dbError(err)
		}
		tx.handle, tx.pool = h, pool
	}
	if err := fn(tx.handle); err != nil {
		tx.done = true
		_ = tx.handle.Rollback()
		return dbError(err)
	}
	return nil
}

func (t *Tx) Commit(ctx context.Context) error   { return t.tx.end(ctx, true) }
func (t *Tx) Rollback(ctx context.Context) error { return t.tx.end(ctx, false) }
func (t *transaction) end(ctx context.Context, commit bool) error {
	t.mu.Lock()
	defer t.mu.Unlock()
	if t.done {
		return ErrTransactionExpired
	}
	t.done = true
	err := ctx.Err()
	if err == nil {
		err = t.ctx.Err()
	}
	if t.handle == nil {
		return err
	}
	if !commit || err != nil {
		rb := t.handle.Rollback()
		if err != nil {
			return err
		}
		return dbError(rb)
	}
	return dbError(t.handle.Commit())
}

// Only a definite serialization failure or deadlock permits replay. No
// external side effects belong in a callback that may run multiple times.
func (o *ORM) Transact(ctx context.Context, readOnly bool, run func(*Tx) error) error {
	once := func() error {
		tx, err := o.begin(ctx, readOnly)
		if err != nil {
			return err
		}
		defer tx.Rollback(context.WithoutCancel(ctx))
		if err = run(tx); err != nil {
			return err
		}
		return tx.Commit(ctx)
	}
	if readOnly {
		return once()
	}
	return retryConflict(ctx, once)
}
func retryConflict(ctx context.Context, run func() error) error {
	for attempt := 0; ; attempt++ {
		if err := ctx.Err(); err != nil {
			return err
		}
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
func (o *ORM) Migrate(ctx context.Context, statements ...string) error {
	for _, statement := range statements {
		if err := retryConflict(ctx, func() error { _, err := o.Raw(ctx, statement); return err }); err != nil {
			return err
		}
	}
	return nil
}
