package database

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"regexp"
	"strings"

	"github.com/nyan233/airim/infra/database/pb"
	"google.golang.org/protobuf/proto"
)

const (
	maxRawRows  = 500
	maxRawBytes = 1 << 20
)

// ErrInvalidSQL marks a local input error. PostgreSQL execution failures are
// returned separately as OperationError.
var ErrInvalidSQL = errors.New("SQL must be non-empty UTF-8 text without NUL")

func rawParameters(query string, args []any) ([]any, error) {
	if !validText(query) || strings.TrimSpace(query) == "" {
		return nil, ErrInvalidSQL
	}
	if len(args) == 0 {
		return nil, nil
	}
	values := make([]any, len(args))
	for i, arg := range args {
		v, err := parameter(arg)
		if err != nil {
			return nil, fmt.Errorf("parameter %d: %w", i+1, err)
		}
		values[i] = v
	}
	return values, nil
}

// Raw runs trusted maintenance statements. Only model CREATE forms expand
// shards. Ad hoc SQL uses the selected database and physical table names.
func (o *ORM) Raw(ctx context.Context, query string, args ...any) (Result, error) {
	q := strings.TrimSpace(query)
	m := createModel.FindStringSubmatchIndex(q)
	if m == nil {
		return o.mutate(ctx, o.database, pgSQL(q, len(args)), args, false, false)
	}
	table := q[m[4]:m[5]]
	pool, r, err := o.route(table)
	if err != nil {
		return Result{}, err
	}
	if r.count == 0 {
		return o.mutate(ctx, pool, pgSQL(q, len(args)), args, false, false)
	}
	if len(args) > 0 || strings.Contains(strings.TrimSuffix(q, ";"), ";") {
		return Result{}, errors.New("expected a single model DDL statement")
	}
	if m[2] >= 0 && !identifier.MatchString(Shard(0).Name(q[m[2]:m[3]])) {
		return Result{}, errors.New("shard index name too long")
	}
	for i := range r.count {
		shard := Shard(i)
		stmt := q[:m[4]] + shard.Name(table) + q[m[5]:]
		if m[2] >= 0 {
			stmt = stmt[:m[2]] + shard.Name(q[m[2]:m[3]]) + stmt[m[3]:]
		}
		if _, err = o.mutate(ctx, pool, pgSQL(stmt, 0), nil, false, false); err != nil {
			return Result{}, err
		}
	}
	return Result{}, nil
}

func (o *ORM) DatabaseName() string {
	if o.database == "" {
		return primary
	}
	return o.database
}

// ExecuteSQL is for the authenticated admin console. Prepare a single
// statement on the chosen database. Never expand logical DDL across shards.
func (o *ORM) ExecuteSQL(ctx context.Context, query string) (result Result, err error) {
	err = o.run(ctx, o.database, func(db executor) error {
		tx, err := db.(*sql.DB).BeginTx(ctx, nil)
		if err != nil {
			return err
		}
		defer tx.Rollback()
		stmt, err := tx.PrepareContext(ctx, pgSQL(query, 0))
		if err != nil {
			return err
		}
		defer stmt.Close()
		res, err := stmt.ExecContext(ctx)
		if err != nil {
			return err
		}
		result.RowsAffected, err = res.RowsAffected()
		if err != nil {
			return err
		}
		return tx.Commit()
	})
	return
}

// Admin's catalog requests quote identifiers with doubled double quotes.
// Pass the decoded name as data, even for tables with unusual names.
var showColumns = regexp.MustCompile(`(?is)^SHOW\s+COLUMNS\s+FROM\s+"((?:""|[^"])+)"\s*;?$`)

const catalogColumns = `SELECT a.attname::text AS "Name",
 pg_catalog.format_type(a.atttypid, a.atttypmod) AS "Type",
 NOT a.attnotnull AS "Nullable",
 EXISTS (SELECT FROM pg_catalog.pg_constraint k WHERE k.conrelid=c.oid AND k.contype='p' AND a.attnum=ANY(k.conkey)) AS "PrimaryKey"
 FROM pg_catalog.pg_attribute a
 JOIN pg_catalog.pg_class c ON c.oid=a.attrelid
 JOIN pg_catalog.pg_namespace n ON n.oid=c.relnamespace
 WHERE n.nspname=current_schema() AND c.relname=$1 AND a.attnum>0 AND NOT a.attisdropped
 ORDER BY a.attnum`

// QueryRaw uses a single prepared statement in a read-only transaction.
// Never fall back to Exec on failure. Callers must check Truncated.
func (o *ORM) QueryRaw(ctx context.Context, query string, args ...any) (*pb.SelectResponse, error) {
	if len(args) == 0 {
		if match := showColumns.FindStringSubmatch(strings.TrimSpace(query)); match != nil {
			query = catalogColumns
			args = []any{strings.ReplaceAll(match[1], `""`, `"`)}
		}
	}
	result := new(pb.SelectResponse)
	err := o.run(ctx, o.database, func(db executor) error {
		ro, err := db.(*sql.DB).BeginTx(ctx, &sql.TxOptions{ReadOnly: true})
		if err != nil {
			return err
		}
		defer ro.Rollback()
		stmt, err := ro.PrepareContext(ctx, pgSQL(query, len(args)))
		if err != nil {
			return err
		}
		defer stmt.Close()
		rows, err := stmt.QueryContext(ctx, args...)
		if err != nil {
			return err
		}
		defer rows.Close()
		result.Columns, err = rows.Columns()
		if err != nil {
			return err
		}
		size := proto.Size(result)
		if size > maxRawBytes {
			return errors.New("column names exceed the Raw result size limit")
		}
		values := make([]any, len(result.Columns))
		dest := make([]any, len(values))
		for i := range dest {
			dest[i] = &values[i]
		}
		for rows.Next() {
			if len(result.Rows) == maxRawRows {
				result.Truncated = true
				break
			}
			if err = rows.Scan(dest...); err != nil {
				return err
			}
			row := &pb.Row{Values: make([]*pb.Value, len(values))}
			for i, v := range values {
				row.Values[i], err = encodeValue(v)
				if err != nil {
					return fmt.Errorf("column %s: %w", result.Columns[i], err)
				}
			}
			size += proto.Size(row) + 4
			if size > maxRawBytes {
				result.Truncated = true
				break
			}
			result.Rows = append(result.Rows, row)
		}
		return rows.Err()
	})
	if err != nil {
		return nil, err
	}
	return result, nil
}

// Only expand the idempotent CREATE forms emitted by the model migrator.
// Raw maintenance SQL is not a general-purpose shard query language.
var createModel = regexp.MustCompile(`(?i)^CREATE\s+(?:(?:UNIQUE\s+)?INDEX\s+IF\s+NOT\s+EXISTS\s+([a-z_][a-z_0-9]*)\s+ON|TABLE\s+IF\s+NOT\s+EXISTS)\s+([a-z_][a-z_0-9]*)\s*\(`)
