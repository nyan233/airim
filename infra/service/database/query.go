package main

import (
	"fmt"
	"regexp"
	"strings"

	"github.com/nyan233/airim/infra/service/database/client/pb"
	"github.com/nyan233/airim/infra/service/database/internal/wire"
)

var identifier = regexp.MustCompile(`^[A-Za-z_][A-Za-z0-9_]{0,62}$`)

func quoted(name string) (string, error) {
	if !identifier.MatchString(name) {
		return "", fmt.Errorf("invalid SQL identifier %q", name)
	}
	return `"` + name + `"`, nil
}

func assignments(fields []*pb.Assignment, update bool) ([]string, []any, error) {
	columns := make([]string, 0, len(fields))
	values := make([]any, 0, len(fields))
	seen := make(map[string]bool, len(fields))
	for _, field := range fields {
		name := field.GetColumn()
		column, err := quoted(name)
		if err != nil {
			return nil, nil, err
		}
		if seen[name] {
			return nil, nil, fmt.Errorf("duplicate assignment to %s", name)
		}
		seen[name] = true
		value, err := wire.Decode(field.GetValue())
		if err != nil {
			return nil, nil, fmt.Errorf("column %s: %w", name, err)
		}
		if update {
			column += " = ?"
		}
		columns = append(columns, column)
		values = append(values, value)
	}
	return columns, values, nil
}

var comparisons = map[pb.Comparison]string{
	pb.Comparison_EQUAL:            "=",
	pb.Comparison_NOT_EQUAL:        "<>",
	pb.Comparison_LESS:             "<",
	pb.Comparison_LESS_OR_EQUAL:    "<=",
	pb.Comparison_GREATER:          ">",
	pb.Comparison_GREATER_OR_EQUAL: ">=",
}

func whereClause(conditions []*pb.Condition, required bool, args []any) (string, []any, error) {
	if len(conditions) == 0 {
		if required {
			return "", nil, fmt.Errorf("at least one filter condition is required")
		}
		return "", args, nil
	}
	terms := make([]string, 0, len(conditions))
	for _, condition := range conditions {
		column, err := quoted(condition.GetColumn())
		if err != nil {
			return "", nil, err
		}
		comparison := condition.GetComparison()
		if comparison == pb.Comparison_IS_NULL || comparison == pb.Comparison_IS_NOT_NULL {
			if condition.GetValue() != nil {
				return "", nil, fmt.Errorf("%s requires no value", comparison)
			}
			term := column + " IS NULL"
			if comparison == pb.Comparison_IS_NOT_NULL {
				term = column + " IS NOT NULL"
			}
			terms = append(terms, term)
			continue
		}
		op, ok := comparisons[comparison]
		if !ok {
			return "", nil, fmt.Errorf("unsupported comparison %s", comparison)
		}
		value, err := wire.Decode(condition.GetValue())
		if err != nil {
			return "", nil, err
		}
		if value == nil {
			return "", nil, fmt.Errorf("use IS_NULL or IS_NOT_NULL for NULL conditions")
		}
		args = append(args, value)
		terms = append(terms, column+" "+op+" ?")
	}
	return " WHERE " + strings.Join(terms, " AND "), args, nil
}

func insertSQL(req *pb.InsertRequest) (string, []any, error) {
	table, err := quoted(req.GetTable())
	if err != nil {
		return "", nil, err
	}
	columns, args, err := assignments(req.GetValues(), false)
	if err != nil {
		return "", nil, err
	}
	if len(columns) == 0 {
		return "INSERT INTO " + table + " VALUES ()", nil, nil
	}
	placeholders := strings.Repeat("?, ", len(columns)-1) + "?"
	return "INSERT INTO " + table + " (" + strings.Join(columns, ", ") + ") VALUES (" + placeholders + ")", args, nil
}

func updateSQL(req *pb.UpdateRequest) (string, []any, error) {
	table, err := quoted(req.GetTable())
	if err != nil {
		return "", nil, err
	}
	sets, args, err := assignments(req.GetValues(), true)
	if err != nil {
		return "", nil, err
	}
	if len(sets) == 0 {
		return "", nil, fmt.Errorf("at least one update assignment is required")
	}
	where, args, err := whereClause(req.GetWhere(), true, args)
	return "UPDATE " + table + " SET " + strings.Join(sets, ", ") + where, args, err
}

func deleteSQL(req *pb.DeleteRequest) (string, []any, error) {
	table, err := quoted(req.GetTable())
	if err != nil {
		return "", nil, err
	}
	where, args, err := whereClause(req.GetWhere(), true, nil)
	return "DELETE FROM " + table + where, args, err
}

func selectSQL(req *pb.SelectRequest) (string, []any, error) {
	table, err := quoted(req.GetTable())
	if err != nil {
		return "", nil, err
	}
	projection := "*"
	if len(req.GetColumns()) != 0 {
		columns := make([]string, 0, len(req.GetColumns()))
		for _, name := range req.GetColumns() {
			column, err := quoted(name)
			if err != nil {
				return "", nil, err
			}
			columns = append(columns, column)
		}
		projection = strings.Join(columns, ", ")
	}
	where, args, err := whereClause(req.GetWhere(), false, nil)
	if err != nil {
		return "", nil, err
	}
	query := "SELECT " + projection + " FROM " + table + where
	if len(req.GetOrder()) > 0 {
		order := make([]string, 0, len(req.GetOrder()))
		for _, item := range req.GetOrder() {
			column, err := quoted(item.GetColumn())
			if err != nil {
				return "", nil, err
			}
			if item.GetDescending() {
				column += " DESC"
			}
			order = append(order, column)
		}
		query += " ORDER BY " + strings.Join(order, ", ")
	}
	if req.Limit != nil {
		query += " LIMIT ?"
		args = append(args, int64(req.GetLimit()))
	}
	return query, args, nil
}
