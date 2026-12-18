package database

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/database/dbtest"
)

type account struct {
	ID   int64
	Name string
}

func (account) DatabaseTable() *Table {
	return &Table{Name: "accounts", Columns: []Column{
		{Name: "id", Field: "ID", PrimaryKey: true, AutoIncrement: true}, {Name: "name", Field: "Name"},
	}}
}

type item struct {
	Conversation int64
	Body         []byte
}

func (item) DatabaseTable() *Table {
	return &Table{Name: "items", Columns: []Column{
		{Name: "conversation_id", Field: "Conversation", PrimaryKey: true}, {Name: "body", Field: "Body"},
	}}
}

func testStore(t *testing.T, limit string) *ORM {
	t.Helper()
	dbtest.Isolate(t)
	t.Setenv("AIRIM_PG_MAX_OPEN", limit)
	path := filepath.Join(t.TempDir(), "routes.toml")
	if err := os.WriteFile(path, []byte("[[pool]]\nname='message'\n[[pool.shard]]\ntables=['items']\ncolumn='conversation_id'\ncount=4\n"), 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("AIRIM_DATABASE_ROUTES", path)
	orm, err := Open(t.Context())
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = orm.Close() })
	if orm.pools["message"].Stats().OpenConnections != 0 {
		t.Fatal("unexpected secondary connection")
	}
	if err := orm.Migrate(t.Context(), "CREATE TABLE IF NOT EXISTS accounts (id INTEGER PRIMARY KEY AUTO_INCREMENT, name TEXT NOT NULL UNIQUE)", "CREATE TABLE IF NOT EXISTS items (conversation_id INTEGER PRIMARY KEY, body BLOB NOT NULL)", "CREATE INDEX IF NOT EXISTS items_body ON items(body)"); err != nil {
		t.Fatal(err)
	}
	return orm
}

func TestPostgresDirect(t *testing.T) {
	orm := testStore(t, "2")
	ctx := t.Context()
	if tables, err := orm.QueryRaw(ctx, "SHOW TABLES;"); err != nil || len(tables.Rows) < 2 {
		t.Fatalf("tables: %v %v", tables, err)
	}
	if cols, err := orm.QueryRaw(ctx, `SHOW COLUMNS FROM "accounts"`); err != nil || len(cols.Rows) != 2 || !cols.Rows[0].Values[3].GetBooleanValue() {
		t.Fatalf("columns: %v %v", cols, err)
	}
	if _, err := orm.ExecuteSQL(ctx, "CREATE TABLE admin_test (id INTEGER PRIMARY KEY)"); err != nil {
		t.Fatal(err)
	}
	if _, err := orm.ExecuteSQL(ctx, "INSERT INTO admin_test VALUES (1); DELETE FROM admin_test"); err == nil {
		t.Fatal("multiple admin statements accepted")
	}
	if result, err := orm.ExecuteSQL(ctx, "INSERT INTO admin_test VALUES (9007199254740993)"); err != nil || result.RowsAffected != 1 {
		t.Fatalf("admin SQL: %+v %v", result, err)
	}
	const special = "a'?; DROP TABLE accounts;--"
	res, err := orm.Insert(ctx, account{Name: special}, "name")
	if err != nil || res.LastInsertID != 1 || res.RowsAffected != 1 {
		t.Fatalf("insert %+v %v", res, err)
	}
	key := Where{Column: "id", Comparison: Equal, Value: int64(1)}
	row, err := First[account](ctx, orm, key)
	if err != nil || row == nil || row.Name != special {
		t.Fatalf("roundtrip %+v %v", row, err)
	}
	data := item{-42, []byte{0, 255, 1}}
	if _, err := orm.Insert(ctx, data); err != nil {
		t.Fatal(err)
	}
	msg, err := orm.ForTable(ctx, "items")
	if err != nil {
		t.Fatal(err)
	}
	got, err := msg.QueryRaw(ctx, "SELECT body FROM "+HashShard(-42, 4).Name("items")+" WHERE conversation_id = ?", int64(-42))
	if err != nil || len(got.Rows) != 1 {
		t.Fatalf("physical route %+v %v", got, err)
	}
	err = orm.Transact(ctx, false, func(tx *Tx) error {
		if _, err := tx.Delete(ctx, account{}, key); err != nil {
			return err
		}
		_, err := tx.Insert(ctx, item{99, []byte{1}})
		return err
	})
	if err == nil || !strings.Contains(err.Error(), "another database") {
		t.Fatalf("cross-database tx: %v", err)
	}
	if row, err := First[account](ctx, orm, key); err != nil || row == nil {
		t.Fatal("lost rolled back row", err)
	}
	if err := orm.Transact(ctx, true, func(tx *Tx) error { _, err := tx.Delete(ctx, account{}, key); return err }); err == nil {
		t.Fatal("read-only write succeeded")
	}
	for _, query := range []string{"DELETE FROM accounts RETURNING id", "SELECT 1; SELECT 2"} {
		if _, err := orm.QueryRaw(ctx, query); err == nil {
			t.Fatalf("accepted %s", query)
		}
	}
	many, err := orm.QueryRaw(ctx, "SELECT generate_series(1,501)")
	if err != nil || len(many.Rows) != 500 || !many.Truncated {
		t.Fatalf("raw row bound: %v", err)
	}
	calls := 0
	err = orm.Transact(ctx, false, func(tx *Tx) error {
		calls++
		_, err := tx.Insert(ctx, account{Name: special}, "name")
		return err
	})
	if err == nil || calls != 1 {
		t.Fatalf("duplicate retries=%d err=%v", calls, err)
	}
	calls = 0
	err = orm.Transact(ctx, false, func(tx *Tx) error {
		calls++
		if _, err := First[account](ctx, tx, key); err != nil {
			return err
		}
		if calls == 1 {
			if _, err := orm.Update(ctx, account{}, Set{"name": "external"}, key); err != nil {
				return err
			}
		}
		_, err := tx.Update(ctx, account{}, Set{"name": "replayed"}, key)
		return err
	})
	if err != nil || calls != 2 {
		t.Fatalf("concurrent update attempts=%d err=%v", calls, err)
	}
	t.Setenv("AIRIM_DATABASE_ROUTES", "")
	if other, err := Open(ctx); err == nil {
		_ = other.Close()
		t.Fatal("accepted conflicting layout")
	}
}

func TestPostgresPoolCancellation(t *testing.T) {
	orm := testStore(t, "1")
	ctx, cancel := context.WithCancel(t.Context())
	defer cancel()
	tx, err := orm.Begin(ctx)
	if err != nil {
		t.Fatal(err)
	}
	if orm.pools[primary].Stats().InUse != 0 {
		t.Fatal("empty tx reserved connection")
	}
	if _, err := tx.Insert(ctx, account{Name: "pending"}, "name"); err != nil {
		t.Fatal(err)
	}
	short, stop := context.WithTimeout(ctx, 30*time.Millisecond)
	defer stop()
	if _, err := First[account](short, orm); !errors.Is(err, context.DeadlineExceeded) {
		t.Fatalf("wait: %v", err)
	}
	cancel()
	check, done := context.WithTimeout(t.Context(), 5*time.Second)
	defer done()
	if row, err := First[account](check, orm); err != nil || row != nil {
		t.Fatalf("cancelled tx %+v %v", row, err)
	}
	if err := tx.Commit(check); !errors.Is(err, context.Canceled) {
		t.Fatalf("commit after cancellation: %v", err)
	}
}
