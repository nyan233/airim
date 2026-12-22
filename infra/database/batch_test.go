package database

import (
	"errors"
	"testing"
)

func TestPostgresInsertBatch(t *testing.T) {
	orm := testStore(t, "64")
	ctx := t.Context()
	if stats := orm.pools["message"].Stats(); stats.MaxOpenConnections != 64 {
		t.Fatal(stats)
	}
	row := func(i int64) item { return item{Conversation: i, Body: []byte{0, byte(i)}} }
	if err := orm.Transact(ctx, false, func(tx *Tx) error {
		if err := tx.InsertBatch(ctx, row(1), account{ID: 1}); err == nil {
			t.Fatal("accepted cross-database batch")
		}
		return tx.InsertBatch(ctx, row(1), row(2), row(3))
	}); err != nil {
		t.Fatal(err)
	}
	tx, err := orm.Begin(ctx)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := tx.Insert(ctx, row(4)); err != nil {
		t.Fatal(err)
	}
	if err := tx.InsertBatch(ctx, row(5), row(2), row(6)); err == nil {
		t.Fatal("accepted duplicate")
	}
	if err := tx.Commit(ctx); !errors.Is(err, ErrTransactionExpired) {
		t.Fatalf("failed batch did not roll back: %v", err)
	}
	for i := int64(1); i <= 6; i++ {
		got, err := First[item](ctx, orm, Where{Column: "conversation_id", Comparison: Equal, Value: i})
		if err != nil || (got != nil) != (i <= 3) || (got != nil && string(got.Body) != string(row(i).Body)) {
			t.Fatalf("row %d: %v, %v", i, got, err)
		}
	}
}
