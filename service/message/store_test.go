package message

import (
	"strings"
	"testing"
)

func TestMessageLayout(t *testing.T) {
	names := map[string]bool{}
	tables := 0
	for _, spec := range schema {
		if !spec.table.Columns[0].PrimaryKey {
			t.Fatalf("%s migration cursor must match the primary key", spec.table.Name)
		}
		for _, col := range spec.table.Columns {
			if col.HasDefault {
				t.Fatalf("update message DDL for default on %s.%s", spec.table.Name, col.Name)
			}
		}
		tables++
		for _, stmt := range spec.ddl() {
			_, tail, ok := strings.Cut(stmt, "IF NOT EXISTS ")
			name, _, _ := strings.Cut(tail, " ")
			if !ok || names[name] || len(name) > 63 {
				t.Fatalf("invalid logical DDL %s", stmt)
			}
			names[name] = true
		}
	}
	if tables != 7 || !names["message_sequence"] || !names["message_blocks_retry"] || !names["message_payloads"] ||
		names["message_group_outbox"] || names["message_outbox"] || names["message_bot_outbox"] {
		t.Fatalf("unexpected logical schema with %d tables", tables)
	}
}
