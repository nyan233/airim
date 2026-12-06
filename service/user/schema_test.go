package user

import (
	"database/sql"
	"testing"

	"github.com/nyan233/sokv"
	sokvsql "github.com/nyan233/sokv/sql"
)

// TestSchemaStatementsAgainstSQL executes the production DDL against the same
// sokv/sql engine used by the database service, so syntax and idempotency are
// checked without running the full Compose stack.
func TestSchemaStatementsAgainstSQL(t *testing.T) {
	kv, err := sokv.Open(sokv.Config{RootDir: t.TempDir(), Name: "user"})
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = kv.Close() })
	db := sql.OpenDB(sokvsql.NewConnector(kv))
	t.Cleanup(func() { _ = db.Close() })

	for round := 0; round < 2; round++ {
		for _, statement := range schemaStatements {
			if _, err := db.Exec(statement); err != nil {
				t.Fatalf("round %d: %v", round, err)
			}
		}
	}

	result, err := db.Exec(`INSERT INTO users
		(account, password_hash, name, avatar_url, gender, signature, mood, created_at, updated_at)
		VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
		"alice_1", "hash", "Alice", "", "male", "", "", 100, 100)
	if err != nil {
		t.Fatalf("insert user: %v", err)
	}
	id, err := result.LastInsertId()
	if err != nil || id != 1 {
		t.Fatalf("last insert id = %d, %v", id, err)
	}

	var name string
	if err := db.QueryRow(`SELECT name FROM users WHERE account = ?`, "alice_1").Scan(&name); err != nil {
		t.Fatalf("select user: %v", err)
	}
	if name != "Alice" {
		t.Fatalf("selected name = %q", name)
	}

	if _, err := db.Exec(`INSERT INTO users
		(account, password_hash, name, avatar_url, gender, signature, mood, created_at, updated_at)
		VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
		"alice_1", "hash2", "Other", "", "female", "", "", 101, 101); err == nil {
		t.Fatal("unique account index did not reject a duplicate")
	}

	if _, err := db.Exec(`INSERT INTO user_sessions (token_hash, user_id, created_at, expires_at) VALUES (?, ?, ?, ?)`,
		"token-hash", id, 100, 200); err != nil {
		t.Fatalf("insert session: %v", err)
	}
	var userID int64
	if err := db.QueryRow(`SELECT user_id FROM user_sessions WHERE token_hash = ?`, "token-hash").Scan(&userID); err != nil {
		t.Fatalf("select session: %v", err)
	}
	if userID != id {
		t.Fatalf("session user id = %d", userID)
	}
}
