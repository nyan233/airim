package database

import (
	"context"
	"database/sql"
	"errors"
)

// ScanRows visits the rows of a fixed, parameterized application statement
// (including UPDATE ... RETURNING). Consume the rows before doing external I/O.
func (o *ORM) ScanRows(ctx context.Context, query string, args []any, visit func(*sql.Rows) error) error {
	values, err := rawParameters(query, args)
	if err != nil {
		return err
	}
	return o.run(ctx, o.database, func(db executor) error {
		rows, err := db.QueryContext(ctx, query, values...)
		if err != nil {
			return err
		}
		defer rows.Close()
		for rows.Next() {
			if err := visit(rows); err != nil {
				return err
			}
		}
		return rows.Err()
	})
}

// ScanRow reads the first row of a fixed, parameterized service query on
// the selected database. Use native PostgreSQL placeholders. Unlike QueryRaw
// this is for trusted application SQL only, never for administrator input.
func (o *ORM) ScanRow(ctx context.Context, query string, args []any, dest ...any) (bool, error) {
	values, err := rawParameters(query, args)
	if err != nil {
		return false, err
	}
	found := false
	err = o.run(ctx, o.database, func(db executor) error {
		err := db.QueryRowContext(ctx, query, values...).Scan(dest...)
		if errors.Is(err, sql.ErrNoRows) {
			return nil
		}
		found = err == nil
		return err
	})
	return found, err
}
