package main

import (
	"bytes"
	"context"
	"database/sql"
	"errors"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/infra/service/database/client/pb"
	"github.com/nyan233/airim/infra/service/database/internal/wire"
	"github.com/nyan233/sokv"
	sokvsql "github.com/nyan233/sokv/sql"
	"google.golang.org/protobuf/proto"
)

func testServer(t *testing.T, timeout time.Duration) *Server {
	t.Helper()
	kv, err := sokv.Open(sokv.Config{RootDir: t.TempDir(), Name: "test"})
	if err != nil {
		t.Fatal(err)
	}
	db := sql.OpenDB(sokvsql.NewConnector(kv))
	s := newServer(db, "test", timeout)
	t.Cleanup(func() {
		if err := s.closeTransactions(); err != nil {
			t.Error(err)
		}
		if err := db.Close(); err != nil {
			t.Error(err)
		}
		if err := kv.Close(); err != nil {
			t.Error(err)
		}
	})
	res, err := s.Raw(context.Background(), &pb.RawRequest{
		Sql: "CREATE TABLE users (id INTEGER PRIMARY KEY AUTO_INCREMENT, note TEXT DEFAULT 'hello', active BOOLEAN, data BLOB)",
	})
	if err != nil || res.GetFailure() != nil {
		t.Fatalf("create users: %v, %v", res, err)
	}
	return s
}

func value(t *testing.T, input any) *pb.Value {
	t.Helper()
	v, err := wire.Encode(input)
	if err != nil {
		t.Fatal(err)
	}
	return v
}

func TestConflictingWriteReportsTypedFailure(t *testing.T) {
	ctx := context.Background()
	s := testServer(t, time.Second)
	begin := func(ownerByte byte) *pb.Transaction {
		owner := bytes.Repeat([]byte{ownerByte}, secretSize)
		res, err := s.Begin(ctx, &pb.BeginRequest{Owner: owner})
		if err != nil || res.GetFailure() != nil {
			t.Fatalf("begin: %v, %v", res, err)
		}
		return &pb.Transaction{Id: res.GetTransactionId(), Owner: owner}
	}
	first, competing := begin(1), begin(2)
	res, err := s.Insert(ctx, &pb.InsertRequest{Table: "users", Transaction: first})
	if err != nil || res.GetFailure() != nil {
		t.Fatalf("first write: %v, %v", res, err)
	}
	res, err = s.Insert(ctx, &pb.InsertRequest{Table: "users", Transaction: competing})
	if err != nil || res.GetFailure().GetCode() != pb.Failure_TRANSACTION_CONFLICT {
		t.Fatalf("competing write: %v, %v", res, err)
	}
	if res, err := s.Commit(ctx, &pb.EndRequest{Transaction: first}); err != nil || res.GetFailure() != nil {
		t.Fatalf("commit first write: %v, %v", res, err)
	}
}

func TestRawQuery(t *testing.T) {
	s := testServer(t, time.Second)
	ctx := t.Context()
	query := func(sql string, args ...*pb.Value) *pb.SelectResponse {
		t.Helper()
		response, err := s.Raw(ctx, &pb.RawRequest{Query: sql, Arguments: args})
		if err != nil || response.GetDatabase() != "test" || response.GetFailure() != nil || response.GetResultSet() == nil {
			t.Fatalf("%s: %v, %v", sql, response, err)
		}
		return response.ResultSet
	}
	tables := query("SHOW TABLES")
	if len(tables.Rows) != 1 || tables.Rows[0].Values[0].GetTextValue() != "users" {
		t.Fatalf("unexpected tables: %v", tables)
	}
	columns := query(`SHOW COLUMNS FROM "users"`)
	if len(columns.Rows) != 4 || columns.Rows[0].Values[0].GetTextValue() != "id" {
		t.Fatalf("unexpected columns: %v", columns)
	}
	empty := query("SELECT id, note FROM users")
	if len(empty.Columns) != 2 || len(empty.Rows) != 0 || empty.Truncated {
		t.Fatalf("empty result: %v", empty)
	}
	inserted, err := s.Raw(ctx, &pb.RawRequest{Sql: "INSERT INTO users (active) VALUES (?)", Arguments: []*pb.Value{value(t, false)}})
	if err != nil || inserted.GetFailure() != nil || inserted.GetRowsAffected() != 1 || inserted.GetLastInsertId() != 1 || inserted.GetResultSet() != nil {
		t.Fatalf("insert: %v, %v", inserted, err)
	}
	for _, request := range []*pb.RawRequest{
		{Query: "/* read */ DELETE FROM users"},
		{Query: "SELECT * FROM users; DELETE FROM users"},
		{Query: "SELECT * FROM missing"},
		{Query: "SHOW TABLES", Sql: "DELETE FROM users"},
	} {
		got, err := s.Raw(ctx, request)
		if err != nil || got.GetFailure() == nil || got.GetResultSet() != nil {
			t.Fatalf("bad query: %v, %v", got, err)
		}
	}
	got := query("/* read */ SELECT id, active, data FROM users WHERE id = ?", value(t, int64(1)))
	if len(got.Rows) != 1 || got.Rows[0].Values[0].GetIntegerValue() != 1 ||
		!proto.Equal(got.Rows[0].Values[1], value(t, false)) || !proto.Equal(got.Rows[0].Values[2], value(t, nil)) {
		t.Fatalf("unexpected values after rejected mutations: %v", got)
	}
}

func TestRawQueryBounds(t *testing.T) {
	s := testServer(t, time.Second)
	ctx := t.Context()
	sql := "INSERT INTO users (note) VALUES " + strings.Repeat("('test'),", maxRawRows) + "('extra')"
	if res, err := s.Raw(ctx, &pb.RawRequest{Sql: sql}); err != nil || res.GetFailure() != nil {
		t.Fatalf("seed rows: %v, %v", res, err)
	}
	for _, tc := range []struct {
		query     string
		count     int
		truncated bool
	}{
		{"SELECT id FROM users", maxRawRows, true},
		{fmt.Sprintf("SELECT id FROM users LIMIT %d", maxRawRows), maxRawRows, false},
	} {
		res, err := s.Raw(ctx, &pb.RawRequest{Query: tc.query})
		got := res.GetResultSet()
		if err != nil || res.GetFailure() != nil || len(got.GetRows()) != tc.count || got.GetTruncated() != tc.truncated {
			t.Fatalf("%s: rows %d, truncated %t, %v, %v", tc.query, len(got.GetRows()), got.GetTruncated(), res.GetFailure(), err)
		}
	}
	large, err := s.Raw(ctx, &pb.RawRequest{Query: "SELECT ? AS data", Arguments: []*pb.Value{value(t, strings.Repeat("x", maxRawBytes))}})
	if err != nil || large.GetFailure() != nil || !large.GetResultSet().GetTruncated() || len(large.GetResultSet().GetRows()) != 0 {
		t.Fatalf("oversized row: %v, %v", large.GetFailure(), err)
	}
}

func TestStructuredCRUD(t *testing.T) {
	ctx := context.Background()
	s := testServer(t, time.Second)
	// Raw is a maintenance interface; using it for DDL is a convention, not an
	// enforced restriction, so arbitrary SQL is accepted.
	res, err := s.Raw(ctx, &pb.RawRequest{Sql: "DELETE FROM users"})
	if err != nil || res.GetFailure() != nil {
		t.Fatalf("maintenance SQL: %v, %v", res, err)
	}
	res, err = s.Insert(ctx, &pb.InsertRequest{Table: "users"})
	if err != nil || res.GetFailure() != nil || res.GetRowsAffected() != 1 || res.GetLastInsertId() != 1 {
		t.Fatalf("insert defaults: %v, %v", res, err)
	}
	note := "text with 'quotes' and ;"
	res, err = s.Insert(ctx, &pb.InsertRequest{Table: "users", Values: []*pb.Assignment{
		{Column: "note", Value: value(t, note)},
		{Column: "active", Value: value(t, true)},
		{Column: "data", Value: value(t, []byte{})},
	}})
	if err != nil || res.GetFailure() != nil || res.GetLastInsertId() != 2 {
		t.Fatalf("insert typed values: %v, %v", res, err)
	}
	query := &pb.SelectRequest{Table: "users", Columns: []string{"note", "active", "data"},
		Order: []*pb.Order{{Column: "id", Descending: true}}, Limit: proto.Uint32(1)}
	found, err := s.Select(ctx, query)
	if err != nil || found.GetFailure() != nil || len(found.GetRows()) != 1 {
		t.Fatalf("select: %v, %v", found, err)
	}
	vals := found.GetRows()[0].GetValues()
	if vals[0].GetTextValue() != note || !vals[1].GetBooleanValue() {
		t.Fatalf("selected values: %v", vals)
	}
	if data, err := wire.Decode(vals[2]); err != nil || data == nil || !bytes.Equal(data.([]byte), []byte{}) {
		t.Fatalf("empty blob did not round trip: %v, %v", data, err)
	}
	id := &pb.Condition{Column: "id", Comparison: pb.Comparison_EQUAL, Value: value(t, int64(2))}
	res, err = s.Update(ctx, &pb.UpdateRequest{Table: "users", Where: []*pb.Condition{id}, Values: []*pb.Assignment{
		{Column: "note", Value: value(t, nil)},
		{Column: "active", Value: value(t, false)},
	}})
	if err != nil || res.GetFailure() != nil || res.GetRowsAffected() != 1 {
		t.Fatalf("update NULL and false: %v, %v", res, err)
	}
	query.Where = []*pb.Condition{{Column: "note", Comparison: pb.Comparison_IS_NULL}}
	found, err = s.Select(ctx, query)
	if err != nil || found.GetFailure() != nil || len(found.GetRows()) != 1 {
		t.Fatalf("select NULL: %v, %v", found, err)
	}
	vals = found.GetRows()[0].GetValues()
	if v, err := wire.Decode(vals[0]); err != nil || v != nil || vals[1].GetBooleanValue() {
		t.Fatalf("partial update result: %v, %v", vals, err)
	}
	res, err = s.Delete(ctx, &pb.DeleteRequest{Table: "users", Where: []*pb.Condition{id}})
	if err != nil || res.GetFailure() != nil || res.GetRowsAffected() != 1 {
		t.Fatalf("delete: %v, %v", res, err)
	}
	res, err = s.Delete(ctx, &pb.DeleteRequest{Table: "users"})
	if err != nil || res.GetFailure().GetCode() != pb.Failure_INVALID_ARGUMENT {
		t.Fatalf("unfiltered delete: %v, %v", res, err)
	}
	query.Table = "users JOIN other"
	found, err = s.Select(ctx, query)
	if err != nil || found.GetFailure().GetCode() != pb.Failure_INVALID_ARGUMENT {
		t.Fatalf("invalid identifier: %v, %v", found, err)
	}
}

func TestTransactionLifecycle(t *testing.T) {
	ctx := context.Background()
	s := testServer(t, 150*time.Millisecond)
	begin := func() *pb.Transaction {
		t.Helper()
		owner := bytes.Repeat([]byte{0x13}, secretSize)
		res, err := s.Begin(ctx, &pb.BeginRequest{Owner: owner})
		if err != nil || res.GetFailure() != nil {
			t.Fatalf("begin: %v, %v", res, err)
		}
		return &pb.Transaction{Id: res.GetTransactionId(), Owner: owner}
	}
	insert := func(ref *pb.Transaction) {
		t.Helper()
		res, err := s.Insert(ctx, &pb.InsertRequest{Table: "users", Transaction: ref})
		if err != nil || res.GetFailure() != nil {
			t.Fatalf("insert in transaction: %v, %v", res, err)
		}
	}
	assertRows := func(ref *pb.Transaction, want int) {
		t.Helper()
		res, err := s.Select(ctx, &pb.SelectRequest{Table: "users", Transaction: ref})
		if err != nil || res.GetFailure() != nil || len(res.GetRows()) != want {
			t.Fatalf("select with transaction=%t: %v, %v", ref != nil, res, err)
		}
	}
	assertExpired := func(ref *pb.Transaction) {
		t.Helper()
		res, err := s.Commit(ctx, &pb.EndRequest{Transaction: ref})
		if err != nil || res.GetFailure().GetCode() != pb.Failure_TRANSACTION_EXPIRED {
			t.Fatalf("expired transaction: %v, %v", res, err)
		}
	}
	tx := begin()
	insert(tx)
	assertRows(tx, 1)
	assertRows(nil, 0)
	assertExpired(&pb.Transaction{Id: tx.Id, Owner: bytes.Repeat([]byte{0x21}, secretSize)})
	res, err := s.Commit(ctx, &pb.EndRequest{Transaction: tx})
	if err != nil || res.GetFailure() != nil {
		t.Fatalf("commit: %v, %v", res, err)
	}
	assertExpired(tx)
	assertRows(nil, 1)

	tx = begin()
	insert(tx)
	bad, err := s.Select(ctx, &pb.SelectRequest{Table: "absent", Transaction: tx})
	if err != nil || bad.GetFailure().GetCode() != pb.Failure_SQL_ERROR {
		t.Fatalf("SQL failure: %v, %v", bad, err)
	}
	assertExpired(tx)
	assertRows(nil, 1)

	tx = begin()
	insert(tx)
	time.Sleep(2 * s.idleTimeout)
	assertExpired(tx)
	assertRows(nil, 1)
}

type userModel struct {
	ID     int64
	Note   *string
	Active *bool
	Data   *[]byte
}

func (userModel) DatabaseTable() *client.Table {
	return &client.Table{
		Name: "users",
		Columns: []client.Column{
			{Name: "id", Field: "ID", Type: "INTEGER", PrimaryKey: true, AutoIncrement: true},
			{Name: "note", Field: "Note", Type: "TEXT", Nullable: true},
			{Name: "active", Field: "Active", Type: "BOOLEAN", Nullable: true},
			{Name: "data", Field: "Data", Type: "BLOB", Nullable: true},
		},
	}
}

func TestORMRPC(t *testing.T) {
	s := testServer(t, time.Second)
	listen := func() net.Listener {
		t.Helper()
		l, err := net.Listen("tcp4", "127.0.0.1:0")
		if err != nil {
			t.Fatal(err)
		}
		return l
	}
	testListener, nameserverListener := listen(), listen()
	address := testListener.Addr().String()
	dbPort := testListener.Addr().(*net.TCPAddr).Port
	nsPort := nameserverListener.Addr().(*net.TCPAddr).Port
	_ = testListener.Close()
	_ = nameserverListener.Close()
	config := filepath.Join(t.TempDir(), "services.json")
	content := fmt.Sprintf(`[{"service":"database","ports":[{"kind":"rpc","port":%d}]},{"service":"nameserver","ports":[{"kind":"rpc","port":%d}]}]`, dbPort, nsPort)
	if err := os.WriteFile(config, []byte(content), 0o600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("AIRIM_SERVICES_FILE", config)
	t.Setenv("AIRIM_BIND_HOST", "127.0.0.1")
	t.Setenv("AIRIM_ADVERTISE_HOST", "127.0.0.1")
	t.Setenv("AIRIM_NAMESERVER_HOST", "127.0.0.1")
	serveCtx, stop := context.WithCancel(context.Background())
	done := make(chan error, 1)
	go func() { done <- serve(serveCtx, s) }()
	t.Cleanup(func() {
		stop()
		select {
		case err := <-done:
			if err != nil {
				t.Errorf("database RPC shutdown: %v", err)
			}
		case <-time.After(25 * time.Second):
			t.Error("database RPC did not shut down")
		}
	})

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	orm := client.NewORM(address)
	var users []userModel
	for {
		tcp, err := net.DialTimeout("tcp4", address, 50*time.Millisecond)
		if err == nil {
			_ = tcp.Close()
			break
		}
		select {
		case <-ctx.Done():
			t.Fatalf("database RPC did not start: %v", err)
		case <-time.After(10 * time.Millisecond):
		}
	}
	note, active, data := "first", true, []byte{}
	res, err := orm.Insert(ctx, userModel{Note: &note, Active: &active, Data: &data})
	if err != nil || res.RowsAffected != 1 || res.LastInsertID != 1 {
		t.Fatalf("ORM insert: %v, %v", res, err)
	}
	tx, err := orm.Begin(ctx)
	if err != nil {
		t.Fatal(err)
	}
	filter := client.Where{Column: "id", Comparison: client.Equal, Value: res.LastInsertID}
	if _, err := tx.Update(ctx, userModel{}, client.Set{"active": false, "note": nil}, filter); err != nil {
		t.Fatal(err)
	}
	if err := tx.Select(ctx, &users, client.Query{}); err != nil || len(users) != 1 {
		t.Fatalf("ORM transactional read: %v, %v", users, err)
	}
	if u := users[0]; u.Note != nil || u.Active == nil || *u.Active || u.Data == nil || *u.Data == nil {
		t.Fatalf("ORM transactional row: %+v", u)
	}
	if err := tx.Rollback(ctx); err != nil {
		t.Fatal(err)
	}
	if err := tx.Commit(ctx); !errors.Is(err, client.ErrTransactionExpired) {
		t.Fatalf("ORM commit stale transaction: %v", err)
	}
	if err := orm.Select(ctx, &users, client.Query{Where: []client.Where{filter}}); err != nil || len(users) != 1 {
		t.Fatalf("ORM read: %v, %v", users, err)
	}
	if u := users[0]; u.Note == nil || *u.Note != note || u.Active == nil || !*u.Active {
		t.Fatalf("ORM row after rollback: %+v", u)
	}
}
