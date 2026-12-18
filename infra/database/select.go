package database

import "context"

// Selector is implemented by ORM and Tx.
type Selector interface {
	Select(context.Context, any, Query) error
}

// First reads at most one model matching the supplied predicates.
func First[T any](ctx context.Context, from Selector, where ...Where) (*T, error) {
	var rows []T
	one := uint32(1)
	if err := from.Select(ctx, &rows, Query{Where: where, Limit: &one}); err != nil || len(rows) == 0 {
		return nil, err
	}
	return &rows[0], nil
}
