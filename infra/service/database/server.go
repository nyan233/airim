package main

import (
	"context"
	"database/sql"
	"errors"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/service/database/client/pb"
	"github.com/nyan233/airim/infra/service/database/internal/wire"
	"github.com/nyan233/sokv"
	"google.golang.org/protobuf/proto"
)

type Server struct {
	db           *sql.DB
	name         string
	idleTimeout  time.Duration
	mu           sync.Mutex
	closed       bool
	transactions map[string]*localTransaction
}

func newServer(db *sql.DB, name string, idleTimeout time.Duration) *Server {
	return &Server{
		db:           db,
		name:         name,
		idleTimeout:  idleTimeout,
		transactions: make(map[string]*localTransaction),
	}
}

func failure(code pb.Failure_Code, err error) *pb.Failure {
	if code == pb.Failure_SQL_ERROR && errors.Is(err, sokv.ErrConflict) {
		code = pb.Failure_TRANSACTION_CONFLICT
	}
	return &pb.Failure{Code: code, Message: err.Error()}
}

type executor interface {
	ExecContext(context.Context, string, ...any) (sql.Result, error)
	QueryContext(context.Context, string, ...any) (*sql.Rows, error)
}

func (s *Server) Insert(ctx context.Context, req *pb.InsertRequest) (*pb.MutationResponse, error) {
	query, args, err := insertSQL(req)
	return s.mutate(ctx, req.GetTransaction(), query, args, err), nil
}

func (s *Server) Update(ctx context.Context, req *pb.UpdateRequest) (*pb.MutationResponse, error) {
	query, args, err := updateSQL(req)
	return s.mutate(ctx, req.GetTransaction(), query, args, err), nil
}

func (s *Server) Delete(ctx context.Context, req *pb.DeleteRequest) (*pb.MutationResponse, error) {
	query, args, err := deleteSQL(req)
	return s.mutate(ctx, req.GetTransaction(), query, args, err), nil
}

func (s *Server) mutate(ctx context.Context, tx *pb.Transaction, query string, args []any, invalid error) *pb.MutationResponse {
	resp := new(pb.MutationResponse)
	if invalid != nil {
		resp.Failure = failure(pb.Failure_INVALID_ARGUMENT, invalid)
		return resp
	}
	resp.Failure = s.run(ctx, tx, func(db executor) error {
		result, err := db.ExecContext(ctx, query, args...)
		if err != nil {
			return err
		}
		resp.LastInsertId, err = result.LastInsertId()
		if err != nil {
			return err
		}
		resp.RowsAffected, err = result.RowsAffected()
		return err
	})
	return resp
}

func (s *Server) Select(ctx context.Context, req *pb.SelectRequest) (*pb.SelectResponse, error) {
	query, args, err := selectSQL(req)
	if err != nil {
		return &pb.SelectResponse{Failure: failure(pb.Failure_INVALID_ARGUMENT, err)}, nil
	}
	return s.query(ctx, req.GetTransaction(), query, args, false), nil
}

// Bound the RPC result for ad-hoc queries without rewriting the statement or
// changing the semantics of structured Select calls.
const (
	maxRawRows  = 500
	maxRawBytes = 1 << 20
)

func (s *Server) query(ctx context.Context, tx *pb.Transaction, query string, args []any, bounded bool) *pb.SelectResponse {
	resp := new(pb.SelectResponse)
	resp.Failure = s.run(ctx, tx, func(db executor) error {
		rows, err := db.QueryContext(ctx, query, args...)
		if err != nil {
			return err
		}
		defer rows.Close()
		resp.Columns, err = rows.Columns()
		if err != nil {
			return err
		}
		var size int
		if bounded {
			size = proto.Size(resp)
			if size > maxRawBytes {
				return errors.New("column names exceed the Raw result size limit")
			}
		}
		values := make([]any, len(resp.Columns))
		dest := make([]any, len(values))
		for i := range dest {
			dest[i] = &values[i]
		}
		for rows.Next() {
			if bounded && len(resp.Rows) == maxRawRows {
				resp.Truncated = true
				break
			}
			if err := rows.Scan(dest...); err != nil {
				return err
			}
			row := &pb.Row{Values: make([]*pb.Value, len(values))}
			for i, value := range values {
				row.Values[i], err = wire.Encode(value)
				if err != nil {
					return err
				}
			}
			if bounded {
				size += proto.Size(row) + 4 // field tag and up to three length bytes
				if size > maxRawBytes {
					resp.Truncated = true
					break
				}
			}
			resp.Rows = append(resp.Rows, row)
		}
		return rows.Err()
	})
	if resp.Failure != nil {
		return &pb.SelectResponse{Failure: resp.Failure}
	}
	return resp
}

// Raw uses sokv/sql's read-only QueryContext for result sets. A rejected
// query must never be retried with ExecContext.
func (s *Server) Raw(ctx context.Context, req *pb.RawRequest) (*pb.MutationResponse, error) {
	if (req.GetQuery() == "") == (req.GetSql() == "") {
		return &pb.MutationResponse{Failure: failure(pb.Failure_INVALID_ARGUMENT, errors.New("set exactly one of query or sql"))}, nil
	}
	args := make([]any, len(req.GetArguments()))
	for i, arg := range req.GetArguments() {
		value, err := wire.Decode(arg)
		if err != nil {
			return &pb.MutationResponse{Failure: failure(pb.Failure_INVALID_ARGUMENT, err)}, nil
		}
		args[i] = value
	}
	if req.GetQuery() != "" {
		result := s.query(ctx, nil, req.GetQuery(), args, true)
		if result.Failure != nil {
			return &pb.MutationResponse{Failure: result.Failure}, nil
		}
		return &pb.MutationResponse{Database: s.name, ResultSet: result}, nil
	}
	resp := s.mutate(ctx, nil, req.GetSql(), args, nil)
	resp.Database = s.name
	return resp, nil
}
