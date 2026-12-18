package message

import (
	"context"
	"errors"
	"fmt"

	"reflect"
	"strconv"
	"strings"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/message/client/model"
)

// MigrateLegacy copies an offline snapshot. Stop all legacy message workers
// (including outbox delivery) before invoking it. Source rows are never deleted.
func MigrateLegacy(ctx context.Context) error {
	store, err := openStore(ctx, true)
	if err != nil {
		return err
	}
	return store.Close()
}

func legacyTables(ctx context.Context, source *db.ORM) ([]tableSpec, error) {
	tables, err := source.QueryRaw(ctx, "SHOW TABLES")
	if err != nil {
		return nil, err
	}
	if tables.Truncated {
		return nil, errors.New("cannot verify legacy message tables: truncated catalog")
	}
	existing := make(map[string]bool)
	for _, r := range tables.Rows {
		existing[r.Values[0].GetTextValue()] = true
	}
	var legacy []tableSpec
	for _, spec := range schema {
		if !existing[spec.table.Name] {
			continue
		}
		query := fmt.Sprintf("SELECT %s FROM %s LIMIT 1", spec.table.Columns[0].Name, spec.table.Name)
		result, err := source.QueryRaw(ctx, query)
		if err != nil {
			return nil, err
		}
		if len(result.Rows) > 0 {
			legacy = append(legacy, spec)
		}
	}
	return legacy, nil
}

func payloadStream(row model.Payload) (int64, error) {
	prefix, tail, ok := strings.Cut(row.Key, ":")
	id, err := strconv.ParseInt(prefix, 10, 64)
	msg, parseErr := strconv.ParseInt(tail, 10, 64)
	if !ok || err != nil || id == 0 || parseErr != nil || msg <= 0 || key(id, msg) != row.Key {
		return 0, errors.New("invalid legacy payload key")
	}
	return id, nil
}

// Page by the original primary key and preserve explicit IDs, including gaps.
// Each page commits independently. A retry verifies already committed rows
// instead of overwriting data or silently ignoring a divergent destination.
func table[T db.Model](keyOf func(T) any, streamOf func(T) (int64, error)) tableSpec {
	var zero T
	t := zero.DatabaseTable()
	copyRows := func(ctx context.Context, src, dst *db.ORM) error {
		pk := t.Columns[0].Name
		limit := uint32(32)
		query := db.Query{Order: []db.Order{{Column: pk}}, Limit: &limit}
		for {
			var rows []T
			if err := src.Select(ctx, &rows, query); err != nil || len(rows) == 0 {
				return err
			}
			err := dst.Transact(ctx, false, func(tx *db.Tx) error {
				for _, row := range rows {
					if streamOf != nil {
						id, err := streamOf(row)
						if err != nil {
							return err
						}
						if id == 0 {
							return errors.New("missing legacy conversation ID")
						}
					}
					old, err := db.First[T](ctx, tx, eq(pk, keyOf(row)))
					if err != nil {
						return err
					}
					if old != nil {
						if !reflect.DeepEqual(*old, row) {
							return errors.New("destination row differs from legacy data")
						}
						continue
					}
					if _, err = tx.Insert(ctx, row); err != nil {
						return err
					}
				}
				return nil
			})
			if err != nil || len(rows) < int(limit) {
				return err
			}
			query.Where = []db.Where{{Column: pk, Comparison: db.Greater, Value: keyOf(rows[len(rows)-1])}}
		}
	}
	return tableSpec{table: t, copyRows: copyRows}
}
