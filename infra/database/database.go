// Package database maps generated models to PostgreSQL. One Open call owns
// the pools of one application process. Views returned by Use and ForTable
// share those pools. A transaction can use exactly one physical database.
package database

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"os"
	"strconv"
	"strings"
	"sync"

	"github.com/nyan233/airim/infra/database/pb"
	"github.com/nyan233/airim/infra/rpc"
)

const primary = "database"

type cluster struct {
	pools     map[string]*sql.DB
	routes    routeMap
	closeOnce sync.Once
	closeErr  error
}

type operations struct {
	*cluster
	database string
	tx       *transaction
	legacy   bool
}

type ORM struct{ operations }

// Open reads PostgreSQL settings and the route map once. The context bounds
// startup only. Close the pools after in-flight requests and MQTT disconnects drain.
func Open(ctx context.Context) (*ORM, error) {
	routes, err := readRoutes(os.Getenv("AIRIM_DATABASE_ROUTES"))
	if err != nil {
		return nil, fmt.Errorf("database routes: %w", err)
	}
	limit := 8
	if raw := os.Getenv("AIRIM_PG_MAX_OPEN"); raw != "" {
		n, e := strconv.Atoi(raw)
		if e != nil || n < 1 {
			return nil, errors.New("AIRIM_PG_MAX_OPEN must be a positive integer")
		}
		limit = n
	}
	names := os.Getenv("AIRIM_DATABASE_NAMES")
	if names == "" {
		names = "message"
	}
	c := &cluster{pools: make(map[string]*sql.DB), routes: routes}
	ok := false
	defer func() {
		if !ok {
			_ = c.close()
		}
	}()
	for _, name := range append([]string{primary}, strings.Split(names, ",")...) {
		name = strings.TrimSpace(name)
		if !identifier.MatchString(name) || name != strings.ToLower(name) || c.pools[name] != nil {
			return nil, fmt.Errorf("invalid or duplicate database name %q", name)
		}
		pool, err := openPostgres(name, limit)
		if err != nil {
			return nil, err
		}
		c.pools[name] = pool
	}
	for table, r := range routes {
		if c.pools[r.pool] == nil {
			return nil, fmt.Errorf("no database %q for table %q", r.pool, table)
		}
	}
	if err = c.verifyLayout(ctx); err != nil {
		return nil, fmt.Errorf("check PostgreSQL layout: %w", err)
	}
	// sql.OpenDB is lazy. A process that uses only the primary database never
	// opens a connection to the message database.
	ok = true
	return &ORM{operations{cluster: c}}, nil
}

func (c *cluster) close() error {
	c.closeOnce.Do(func() {
		for _, p := range c.pools {
			c.closeErr = errors.Join(c.closeErr, p.Close())
		}
	})
	return c.closeErr
}

func (o *ORM) Close() error {
	return o.cluster.close()
}

func (o *ORM) Use(ctx context.Context, name string) (*ORM, error) {
	pool := o.pools[name]
	if pool == nil {
		return nil, fmt.Errorf("unknown database %q", name)
	}
	if err := pool.PingContext(ctx); err != nil {
		return nil, err
	}
	return &ORM{operations{cluster: o.cluster, database: name}}, nil
}

func (o *ORM) ForTable(ctx context.Context, table string) (*ORM, error) {
	r, ok := o.routes[table]
	if !ok {
		return nil, fmt.Errorf("missing database route for %q", table)
	}
	return o.Use(ctx, r.pool)
}

// LegacySource is exclusively for the offline copy from pre-sharding tables.
// Callers must explicitly select this view. Normal CRUD always resolves routes.
func (o *ORM) LegacySource() *ORM {
	return &ORM{operations{cluster: o.cluster, database: primary, legacy: true}}
}

type Result struct{ RowsAffected, LastInsertID int64 }

var (
	ErrTransactionExpired  = errors.New("database transaction expired")
	ErrTransactionConflict = errors.New("database transaction conflict")
	ErrTransactionBusy     = errors.New("database transaction capacity exhausted") // legacy error code
)

type OperationError struct {
	Code    pb.Failure_Code
	Message string
	cause   error
}

func (e *OperationError) Error() string { return fmt.Sprintf("database %s: %s", e.Code, e.Message) }
func (e *OperationError) Is(target error) bool {
	return target == ErrTransactionConflict && e.Code == pb.Failure_TRANSACTION_CONFLICT ||
		target == ErrTransactionExpired && e.Code == pb.Failure_TRANSACTION_EXPIRED ||
		target == ErrTransactionBusy && e.Code == pb.Failure_TRANSACTION_BUSY
}
func (e *OperationError) Unwrap() error {
	if e.Code == pb.Failure_TRANSACTION_CONFLICT || e.Code == pb.Failure_TRANSACTION_BUSY {
		return &rpc.RemoteError{Source: "database", Code: int32(e.Code), Message: e.Message}
	}
	return e.cause
}
func dbError(err error) error {
	if err == nil || errors.Is(err, context.Canceled) || errors.Is(err, context.DeadlineExceeded) {
		return err
	}
	code := pb.Failure_SQL_ERROR
	if pgConflict(err) {
		code = pb.Failure_TRANSACTION_CONFLICT
	}
	return &OperationError{Code: code, Message: err.Error(), cause: err}
}
