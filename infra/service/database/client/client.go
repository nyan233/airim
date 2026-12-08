// Package client maps generated Go models to the database service's structured
// requests. Explicit transactions use the same CRUD methods as an ORM.
package client

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/database/client/pb"
	"github.com/nyan233/airim/infra/service/database/internal/wire"
)

var ErrTransactionExpired = errors.New("database transaction expired")
var ErrTransactionConflict = errors.New("database transaction conflict")

// OperationError reports a failure returned by the database service.
type OperationError struct {
	Code    pb.Failure_Code
	Message string
}

func (e *OperationError) Error() string {
	return fmt.Sprintf("database %s: %s", e.Code, e.Message)
}

func (e *OperationError) Is(target error) bool {
	return (target == ErrTransactionExpired && e.Code == pb.Failure_TRANSACTION_EXPIRED) ||
		(target == ErrTransactionConflict && e.Code == pb.Failure_TRANSACTION_CONFLICT)
}

func (e *OperationError) Unwrap() error {
	if e.Code == pb.Failure_TRANSACTION_CONFLICT {
		return &rpc.RemoteError{Source: "database", Code: int32(e.Code), Message: e.Message}
	}
	return nil
}

// Result reports the number of changed rows and any generated primary key.
type Result struct {
	RowsAffected int64
	LastInsertID int64
}

type ORM struct{ operations }

// NewORM creates a database model client. An empty address enables discovery.
func NewORM(address string) *ORM {
	return &ORM{operations{client: NewClient(address)}}
}

type operations struct {
	client      *Client
	transaction *pb.Transaction
}

type response interface {
	GetFailure() *pb.Failure
}

func checkResponse(res response, err error) error {
	if err != nil {
		return err
	}
	if fail := res.GetFailure(); fail != nil {
		return &OperationError{Code: fail.GetCode(), Message: fail.GetMessage()}
	}
	return nil
}

func mutationResult(res *pb.MutationResponse, err error) (Result, error) {
	if err := checkResponse(res, err); err != nil {
		return Result{}, err
	}
	return Result{RowsAffected: res.GetRowsAffected(), LastInsertID: res.GetLastInsertId()}, nil
}

// Raw executes maintenance SQL. Callers conventionally use it for table and
// index DDL; the service does not restrict the statement type.
func (o *ORM) Raw(ctx context.Context, statement string, args ...any) (Result, error) {
	req := &pb.RawRequest{Sql: statement}
	for i, arg := range args {
		value, err := wire.Encode(arg)
		if err != nil {
			return Result{}, fmt.Errorf("argument %d: %w", i+1, err)
		}
		req.Arguments = append(req.Arguments, value)
	}
	return mutationResult(o.client.Raw(ctx, req))
}

// Tx represents one server-side transaction. Finish it with Commit or Rollback.
type Tx struct{ operations }

func (o *ORM) Begin(ctx context.Context) (*Tx, error) {
	return o.begin(ctx, false)
}

func (o *ORM) BeginReadOnly(ctx context.Context) (*Tx, error) {
	return o.begin(ctx, true)
}

func (o *ORM) begin(ctx context.Context, readOnly bool) (*Tx, error) {
	owner := make([]byte, 32)
	if _, err := rand.Read(owner); err != nil {
		return nil, err
	}
	res, err := o.client.Begin(ctx, &pb.BeginRequest{Owner: owner, ReadOnly: readOnly})
	if err := checkResponse(res, err); err != nil {
		return nil, err
	}
	return &Tx{operations{client: o.client, transaction: &pb.Transaction{
		Id:    res.GetTransactionId(),
		Owner: owner,
	}}}, nil
}

func (tx *Tx) Commit(ctx context.Context) error {
	return checkResponse(tx.client.Commit(ctx, &pb.EndRequest{Transaction: tx.transaction}))
}

func (tx *Tx) Rollback(ctx context.Context) error {
	return checkResponse(tx.client.Rollback(ctx, &pb.EndRequest{Transaction: tx.transaction}))
}
