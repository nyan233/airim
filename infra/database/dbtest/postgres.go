// Package dbtest isolates opt-in integration tests, including subprocesses.
package dbtest

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"os"
	"testing"
	"time"

	"github.com/jackc/pgx/v5"
)

// Isolate selects a fresh schema on each database. The test role must have
// CREATE on both disposable databases. Never fall back to the public schema.
func Isolate(t *testing.T) {
	t.Helper()
	if os.Getenv("AIRIM_TEST_POSTGRES") != "1" {
		t.Skip("set AIRIM_TEST_POSTGRES=1 with disposable PostgreSQL databases database and message")
	}
	var token [12]byte
	if _, err := rand.Read(token[:]); err != nil {
		t.Fatal(err)
	}
	schema := "airim_test_" + hex.EncodeToString(token[:])
	ctx := t.Context()
	for _, name := range []string{"database", "message"} {
		conn, err := pgx.Connect(ctx, "dbname="+name)
		if err != nil {
			t.Fatal(err)
		}
		if _, err = conn.Exec(ctx, "CREATE SCHEMA "+schema); err != nil {
			_ = conn.Close(ctx)
			t.Fatal(err)
		}
		t.Cleanup(func() {
			ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
			defer cancel()
			defer conn.Close(ctx)
			if _, err := conn.Exec(ctx, "DROP SCHEMA "+schema+" CASCADE"); err != nil {
				t.Error(err)
			}
		})
	}
	t.Setenv("PGOPTIONS", "-c search_path="+schema)
	t.Setenv("AIRIM_DATABASE_NAMES", "message")
	t.Setenv("AIRIM_DATABASE_ROUTES", "")
}
