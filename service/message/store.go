package message

import (
	"context"
	"errors"
	"fmt"
	"strings"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/message/client/model"
)

type tableSpec struct {
	table    *db.Table
	copyRows func(context.Context, *db.ORM, *db.ORM) error
}

// Shard message headers, payloads and blocks by conversation. Directories
// and progress remain directly queryable in the same database.
var schema = []tableSpec{
	table(func(r model.Conversation) any { return r.Id }, nil),
	table(func(r model.GroupStream) any { return r.Id }, nil),
	table(func(r model.Cursor) any { return r.Key }, nil),
	table(func(r model.Read) any { return r.Key }, nil),
	table(func(r model.Meta) any { return r.Key }, func(r model.Meta) (int64, error) { return r.ConversationId, nil }),
	table(func(r model.Payload) any { return r.Key }, payloadStream),
	table(func(r model.Block) any { return r.RecordKey }, func(r model.Block) (int64, error) { return r.ConversationId, nil }),
}

// The shared ORM expands logical tables and indexes from the route map.
func (spec tableSpec) ddl() []string {
	t := spec.table
	columns := make([]string, 0, len(t.Columns))
	for _, c := range t.Columns {
		col := c.Name + " " + c.Type
		if c.PrimaryKey {
			col += " PRIMARY KEY"
		} else if !c.Nullable {
			col += " NOT NULL"
		}
		if c.AutoIncrement {
			col += " AUTO_INCREMENT"
		}
		columns = append(columns, col)
	}
	ddl := []string{fmt.Sprintf("CREATE TABLE IF NOT EXISTS %s (%s)", t.Name, strings.Join(columns, ", "))}
	for _, index := range t.Indexes {
		unique := ""
		if index.Unique {
			unique = "UNIQUE "
		}
		ddl = append(ddl, fmt.Sprintf("CREATE %sINDEX IF NOT EXISTS %s ON %s (%s)", unique, index.Name, t.Name, strings.Join(index.Columns, ", ")))
	}
	return ddl
}

func openStore(ctx context.Context, migrate bool) (*db.ORM, error) {
	source, err := db.Open(ctx)
	if err != nil {
		return nil, err
	}
	ready := false
	defer func() {
		if !ready {
			_ = source.Close()
		}
	}()
	store, err := source.ForTable(ctx, "message_schema")
	if err != nil {
		return nil, fmt.Errorf("open message database: %w", err)
	}
	// Publish the schema version only after all indexes and any legacy rows
	// are in place. Restarts skip the thousands of individual DDL calls.
	if err := store.Migrate(ctx, "CREATE TABLE IF NOT EXISTS message_schema (version INTEGER PRIMARY KEY)"); err != nil {
		return nil, err
	}
	// Additive tables belong to this selected database, including on v1
	// installations. No change to the persisted shard routing fingerprint.
	for _, spec := range []tableSpec{
		{table: model.PushRetry{}.DatabaseTable()},
		{table: model.RevocationHead{}.DatabaseTable()},
		{table: model.Revocation{}.DatabaseTable()},
	} {
		if err := store.Migrate(ctx, spec.ddl()...); err != nil {
			return nil, err
		}
	}
	state, err := store.QueryRaw(ctx, "SELECT version FROM message_schema")
	if err != nil {
		return nil, err
	}
	if len(state.Rows) > 0 {
		if len(state.Rows) != 1 || state.Rows[0].Values[0].GetIntegerValue() != 1 {
			return nil, errors.New("unsupported message schema version")
		}
		ready = true
		return store, nil
	}
	legacy, err := legacyTables(ctx, source)
	if err != nil {
		return nil, err
	}
	if !migrate && len(legacy) != 0 {
		return nil, errors.New("legacy messages found: stop all message writers and run message -migrate before starting")
	}
	for _, spec := range schema {
		if err := store.Migrate(ctx, spec.ddl()...); err != nil {
			return nil, fmt.Errorf("create %s: %w", spec.table.Name, err)
		}
	}
	for _, spec := range legacy {
		if err := spec.copyRows(ctx, source.LegacySource(), store); err != nil {
			return nil, fmt.Errorf("migrate %s: %w", spec.table.Name, err)
		}
		// Copying explicit IDs does not advance a PostgreSQL identity sequence.
		for _, col := range spec.table.Columns {
			if !col.AutoIncrement {
				continue
			}
			q := fmt.Sprintf("SELECT setval(pg_get_serial_sequence(?, ?), GREATEST(MAX(%s), nextval(pg_get_serial_sequence(?, ?))), true) FROM %s", col.Name, spec.table.Name)
			if _, err = store.Raw(ctx, q, spec.table.Name, col.Name, spec.table.Name, col.Name); err != nil {
				return nil, err
			}
		}
	}
	if err := store.Migrate(ctx, "INSERT IGNORE INTO message_schema (version) VALUES (1)"); err != nil {
		return nil, err
	}
	ready = true
	return store, nil
}
