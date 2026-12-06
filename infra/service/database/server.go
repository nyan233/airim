package main

import (
	"context"
	"crypto/sha256"
	"crypto/subtle"
	"database/sql"
	"fmt"
	"regexp"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/service/database/client/pb"
	"github.com/nyan233/airim/infra/service/database/internal/wire"
)

type Server struct {
	db           *sql.DB
	rawEnabled   bool
	rawToken     [sha256.Size]byte
	idleTimeout  time.Duration
	mu           sync.Mutex
	closed       bool
	transactions map[string]*localTransaction
}

func newServer(db *sql.DB, rawToken string, idleTimeout time.Duration) *Server {
	return &Server{
		db:           db,
		rawEnabled:   rawToken != "",
		rawToken:     sha256.Sum256([]byte(rawToken)),
		idleTimeout:  idleTimeout,
		transactions: make(map[string]*localTransaction),
	}
}

func failure(code pb.Failure_Code, err error) *pb.Failure {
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
	resp := new(pb.SelectResponse)
	if err != nil {
		resp.Failure = failure(pb.Failure_INVALID_ARGUMENT, err)
		return resp, nil
	}
	resp.Failure = s.run(ctx, req.GetTransaction(), func(db executor) error {
		rows, err := db.QueryContext(ctx, query, args...)
		if err != nil {
			return err
		}
		defer rows.Close()
		resp.Columns, err = rows.Columns()
		if err != nil {
			return err
		}
		values := make([]any, len(resp.Columns))
		dest := make([]any, len(values))
		for i := range dest {
			dest[i] = &values[i]
		}
		for rows.Next() {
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
			resp.Rows = append(resp.Rows, row)
		}
		return rows.Err()
	})
	if resp.Failure != nil {
		resp.Columns, resp.Rows = nil, nil
	}
	return resp, nil
}

var adminDDL = regexp.MustCompile(`(?i)^\s*(create\s+(table|(?:unique\s+)?index)|alter\s+table|drop\s+(table|index)|rename\s+table)\b`)

func (s *Server) Raw(ctx context.Context, req *pb.RawRequest) (*pb.MutationResponse, error) {
	token := sha256.Sum256([]byte(req.GetOperatorToken()))
	if !s.rawEnabled || subtle.ConstantTimeCompare(token[:], s.rawToken[:]) != 1 {
		return &pb.MutationResponse{Failure: failure(pb.Failure_PERMISSION_DENIED, fmt.Errorf("operator authorization required"))}, nil
	}
	if !adminDDL.MatchString(req.GetSql()) {
		return &pb.MutationResponse{Failure: failure(pb.Failure_INVALID_ARGUMENT, fmt.Errorf("Raw accepts table and index DDL"))}, nil
	}
	args := make([]any, len(req.GetArguments()))
	for i, arg := range req.GetArguments() {
		value, err := wire.Decode(arg)
		if err != nil {
			return &pb.MutationResponse{Failure: failure(pb.Failure_INVALID_ARGUMENT, err)}, nil
		}
		args[i] = value
	}
	return s.mutate(ctx, nil, req.GetSql(), args, nil), nil
}
