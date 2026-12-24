package database

import (
	"bytes"
	_ "embed"
	"errors"
	"fmt"
	"os"
	"strconv"
	"strings"

	"github.com/pelletier/go-toml/v2"
)

//go:embed config/routes.toml
var defaultRoutes []byte

type tableRoute struct {
	pool           string
	count          uint16
	column, prefix string
}
type routeMap map[string]tableRoute

func readRoutes(path string) (routeMap, error) {
	data := defaultRoutes
	if path != "" {
		var err error
		if data, err = os.ReadFile(path); err != nil {
			return nil, err
		}
	}
	return parseRoutes(data)
}

func parseRoutes(data []byte) (routeMap, error) {
	var cfg struct {
		Pool []struct {
			Name   string
			Tables []string
			Shard  []struct {
				Tables         []string
				Count          uint16
				Column, Prefix string
			}
		}
	}
	if err := toml.NewDecoder(bytes.NewReader(data)).DisallowUnknownFields().Decode(&cfg); err != nil {
		return nil, err
	}
	routes := make(routeMap)
	names := make(map[string]bool)
	valid := func(name string) bool { return identifier.MatchString(name) && strings.ToLower(name) == name }
	add := func(t string, r tableRoute) error {
		if !valid(t) || names[t] {
			return fmt.Errorf("invalid or duplicate table route %q", t)
		}
		names[t] = true
		for i := range r.count {
			name := Shard(i).Name(t)
			if !valid(name) || names[name] {
				return fmt.Errorf("invalid or overlapping shard %q", name)
			}
			names[name] = true
		}
		routes[t] = r
		return nil
	}
	for _, p := range cfg.Pool {
		if !valid(p.Name) {
			return nil, fmt.Errorf("invalid route pool %q", p.Name)
		}
		for _, t := range p.Tables {
			if err := add(t, tableRoute{pool: p.Name}); err != nil {
				return nil, err
			}
		}
		for _, s := range p.Shard {
			if len(s.Tables) == 0 || s.Count < 1 || s.Count > 256 || s.Column == s.Prefix || s.Column != "" && !valid(s.Column) || s.Prefix != "" && !valid(s.Prefix) {
				return nil, fmt.Errorf("invalid shard rule in pool %s", p.Name)
			}
			for _, t := range s.Tables {
				if err := add(t, tableRoute{p.Name, s.Count, s.Column, s.Prefix}); err != nil {
					return nil, err
				}
			}
		}
	}
	return routes, nil
}

func (s *cluster) resolve(pool, table string) (string, tableRoute, error) {
	r, ok := s.routes[table]
	if !ok {
		if i := strings.LastIndexByte(table, '_'); i >= 0 && len(table)-i == 4 && s.routes[table[:i]].count > 0 {
			if _, err := strconv.ParseUint(table[i+1:], 10, 16); err == nil {
				return "", tableRoute{}, errors.New("use a logical table for sharded CRUD")
			}
		}
	}
	if !ok {
		return pool, tableRoute{}, nil
	}
	if pool != "" && pool != r.pool {
		return "", tableRoute{}, fmt.Errorf("table %s belongs to a different database", table)
	}
	return r.pool, r, nil
}

func (r tableRoute) physical(table string, insert, update []assignment, where []Where) (string, error) {
	if r.count == 0 {
		return table, nil
	}
	var key int64
	var found, havePrefix, haveColumn bool
	accept := func(name string, v any) error {
		var id int64
		switch {
		case r.column != "" && name == r.column:
			value, ok := v.(int64)
			if !ok {
				return fmt.Errorf("%s must be an integer", name)
			}
			id = value
			haveColumn = true
		case r.prefix != "" && name == r.prefix:
			text, _ := v.(string)
			head, tail, ok := strings.Cut(text, ":")
			var err error
			id, err = strconv.ParseInt(head, 10, 64)
			if !ok || tail == "" || err != nil || strconv.FormatInt(id, 10) != head {
				return fmt.Errorf("invalid shard prefix on %s", name)
			}
			havePrefix = true
		default:
			return nil
		}
		if found && key != id {
			return errors.New("inconsistent shard keys")
		}
		key, found = id, true
		return nil
	}
	for _, a := range insert {
		if err := accept(a.name, a.value); err != nil {
			return "", err
		}
	}
	for _, c := range where {
		if c.Comparison == Equal {
			if err := accept(c.Column, c.Value); err != nil {
				return "", err
			}
		} else if values, ok := c.Value.(inValues); ok && c.Column == r.prefix {
			for _, value := range values {
				if err := accept(c.Column, value); err != nil {
					return "", err
				}
			}
		}
	}
	for _, a := range update {
		if a.name == r.column || a.name == r.prefix {
			return "", errors.New("cannot update a shard key")
		}
	}
	if !found || (insert != nil && ((r.column != "" && !haveColumn) || (r.prefix != "" && !havePrefix))) {
		return "", fmt.Errorf("missing shard key for %s", table)
	}
	return HashShard(key, r.count).Name(table), nil
}

func (o operations) route(table string) (string, tableRoute, error) {
	if o.legacy {
		return primary, tableRoute{}, nil
	}
	return o.resolve(o.database, table)
}
