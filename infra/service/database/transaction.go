package main

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"database/sql"
	"errors"
	"fmt"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/service/database/client/pb"
)

const secretSize = 32

var errTransactionExpired = errors.New("database transaction expired")

type localTransaction struct {
	mu      sync.Mutex
	tx      *sql.Tx
	owner   [sha256.Size]byte
	timer   *time.Timer
	expires time.Time
}

func (s *Server) Begin(ctx context.Context, req *pb.BeginRequest) (*pb.BeginResponse, error) {
	if len(req.GetOwner()) != secretSize {
		return &pb.BeginResponse{Failure: failure(pb.Failure_INVALID_ARGUMENT, fmt.Errorf("transaction owner must contain %d bytes", secretSize))}, nil
	}
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	id := make([]byte, secretSize)
	if _, err := rand.Read(id); err != nil {
		return nil, err
	}
	// database/sql uses this context for the lifetime of the transaction.
	tx, err := s.db.BeginTx(context.Background(), &sql.TxOptions{ReadOnly: req.GetReadOnly()})
	if err != nil {
		return &pb.BeginResponse{Failure: failure(pb.Failure_SQL_ERROR, err)}, nil
	}
	if err := ctx.Err(); err != nil {
		return nil, errors.Join(err, tx.Rollback())
	}
	session := &localTransaction{tx: tx, owner: sha256.Sum256(req.GetOwner())}
	key := string(id)
	session.mu.Lock()
	defer session.mu.Unlock()
	s.mu.Lock()
	if s.closed {
		s.mu.Unlock()
		return nil, errors.Join(errors.New("database service closed"), tx.Rollback())
	}
	s.transactions[key] = session
	s.mu.Unlock()
	s.refreshLocked(key, session)
	return &pb.BeginResponse{TransactionId: id}, nil
}

// acquire returns a locked, unexpired transaction bound to the caller's owner
// credential. Callers must unlock the session after finishing the operation.
func (s *Server) acquire(ref *pb.Transaction) (*localTransaction, error) {
	if len(ref.GetId()) != secretSize || len(ref.GetOwner()) != secretSize {
		return nil, errTransactionExpired
	}
	key := string(ref.GetId())
	s.mu.Lock()
	session := s.transactions[key]
	s.mu.Unlock()
	owner := sha256.Sum256(ref.GetOwner())
	if session == nil || subtle.ConstantTimeCompare(owner[:], session.owner[:]) != 1 {
		return nil, errTransactionExpired
	}
	session.mu.Lock()
	if session.tx == nil {
		session.mu.Unlock()
		return nil, errTransactionExpired
	}
	if !time.Now().Before(session.expires) {
		_ = s.finishLocked(key, session, false)
		session.mu.Unlock()
		return nil, errTransactionExpired
	}
	return session, nil
}

func (s *Server) refreshLocked(key string, session *localTransaction) {
	if session.timer != nil {
		session.timer.Stop()
	}
	expires := time.Now().Add(s.idleTimeout)
	session.expires = expires
	session.timer = time.AfterFunc(time.Until(expires), func() {
		session.mu.Lock()
		defer session.mu.Unlock()
		if session.tx != nil && session.expires.Equal(expires) {
			_ = s.finishLocked(key, session, false)
		}
	})
}

func (s *Server) finishLocked(key string, session *localTransaction, commit bool) error {
	session.timer.Stop()
	var err error
	if commit {
		err = session.tx.Commit()
	} else {
		err = session.tx.Rollback()
	}
	session.tx = nil
	s.mu.Lock()
	delete(s.transactions, key)
	s.mu.Unlock()
	return err
}

func (s *Server) run(ctx context.Context, ref *pb.Transaction, call func(executor) error) *pb.Failure {
	if ref == nil {
		if err := call(s.db); err != nil {
			return failure(pb.Failure_SQL_ERROR, err)
		}
		return nil
	}
	session, err := s.acquire(ref)
	if err != nil {
		return failure(pb.Failure_TRANSACTION_EXPIRED, err)
	}
	defer session.mu.Unlock()
	if err := ctx.Err(); err != nil {
		return failure(pb.Failure_SQL_ERROR, err)
	}
	key := string(ref.GetId())
	if err := call(session.tx); err != nil {
		// sokv/sql rolls back the whole transaction when execution fails.
		rollbackErr := s.finishLocked(key, session, false)
		if errors.Is(err, sql.ErrTxDone) {
			return failure(pb.Failure_TRANSACTION_EXPIRED, errTransactionExpired)
		}
		return failure(pb.Failure_SQL_ERROR, errors.Join(err, rollbackErr))
	}
	s.refreshLocked(key, session)
	return nil
}

func (s *Server) Commit(ctx context.Context, req *pb.EndRequest) (*pb.EndResponse, error) {
	return s.end(ctx, req.GetTransaction(), true)
}

func (s *Server) Rollback(ctx context.Context, req *pb.EndRequest) (*pb.EndResponse, error) {
	return s.end(ctx, req.GetTransaction(), false)
}

func (s *Server) end(ctx context.Context, ref *pb.Transaction, commit bool) (*pb.EndResponse, error) {
	session, err := s.acquire(ref)
	if err != nil {
		return &pb.EndResponse{Failure: failure(pb.Failure_TRANSACTION_EXPIRED, err)}, nil
	}
	defer session.mu.Unlock()
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	resp := new(pb.EndResponse)
	if err := s.finishLocked(string(ref.GetId()), session, commit); err != nil {
		resp.Failure = failure(pb.Failure_SQL_ERROR, err)
	}
	return resp, nil
}

func (s *Server) closeTransactions() error {
	s.mu.Lock()
	s.closed = true
	sessions := make(map[string]*localTransaction, len(s.transactions))
	for key, session := range s.transactions {
		sessions[key] = session
	}
	s.mu.Unlock()
	var err error
	for key, session := range sessions {
		session.mu.Lock()
		if session.tx != nil {
			err = errors.Join(err, s.finishLocked(key, session, false))
		}
		session.mu.Unlock()
	}
	return err
}
