package database

import (
	"reflect"
	"testing"
)

func TestInBindsIDsWithoutInterpolatingValues(t *testing.T) {
	table := &Table{Columns: []Column{{Name: "device_id"}, {Name: "user_id"}}}
	var q statement
	err := q.filters(table, []Where{In("device_id", []string{"d_'1", "d_2"}), In("user_id", []int64{3, 4})}, false)
	if err != nil {
		t.Fatal(err)
	}
	if q.String() != ` WHERE "device_id" IN ($1, $2) AND "user_id" IN ($3, $4)` || !reflect.DeepEqual(q.args, []any{"d_'1", "d_2", int64(3), int64(4)}) {
		t.Fatalf("unexpected IN bindings: %s %v", q.String(), q.args)
	}
	for _, w := range []Where{In("user_id", []int64{}), In("unknown", []int64{7})} {
		var bad statement
		if err := bad.filters(table, []Where{w}, true); err == nil {
			t.Fatal("invalid filter accepted")
		}
	}
}
