package main

import (
	"context"
	"errors"
	"fmt"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/service/cronjob/client/model"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
	"google.golang.org/protobuf/proto"
)

func (s *Server) migrate(ctx context.Context) error {
	// PostgreSQL can still report a duplicate catalog row for concurrent
	// CREATE ... IF NOT EXISTS on first boot. Replay the idempotent schema
	// only for duplicate key, relation, or object errors during migration.
	for attempt := 0; ; attempt++ {
		err := s.ensureSchema(ctx)
		var pg interface{ SQLState() string }
		if err == nil || attempt >= 5 || !errors.As(err, &pg) {
			return err
		}
		switch pg.SQLState() {
		case "23505", "42P07", "42710":
		default:
			return err
		}
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(25 * time.Millisecond << attempt):
		}
	}
}

func (s *Server) ensureSchema(ctx context.Context) error {
	return s.db.Migrate(ctx,
		`CREATE TABLE IF NOT EXISTS cronjob_scheduler_state(id TEXT PRIMARY KEY,term INTEGER NOT NULL,revision INTEGER NOT NULL)`,
		`INSERT INTO cronjob_scheduler_state(id,term,revision) VALUES('scheduler',0,0) ON CONFLICT DO NOTHING`,
		`CREATE TABLE IF NOT EXISTS cronjob_jobs(job_key TEXT PRIMARY KEY,job_type TEXT NOT NULL,enabled BOOLEAN NOT NULL,archived BOOLEAN NOT NULL,
        next_run_at_ms INTEGER NOT NULL,config BLOB NOT NULL,active_run_id TEXT NOT NULL,last_run_id TEXT NOT NULL)`,
		`CREATE INDEX IF NOT EXISTS cronjob_due ON cronjob_jobs(next_run_at_ms,job_key) WHERE next_run_at_ms>0`,
		`CREATE TABLE IF NOT EXISTS cronjob_runs(run_id TEXT PRIMARY KEY,trigger_key TEXT NOT NULL,job_key TEXT NOT NULL,
        trigger_kind TEXT NOT NULL,created_at_ms INTEGER NOT NULL,state TEXT NOT NULL,detail BLOB NOT NULL)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS cronjob_trigger ON cronjob_runs(trigger_key)`,
		`CREATE INDEX IF NOT EXISTS cronjob_history ON cronjob_runs(job_key,run_id)`,
		`CREATE TABLE IF NOT EXISTS cronjob_run_shards(id TEXT PRIMARY KEY,run_id TEXT NOT NULL,executor_index INTEGER NOT NULL,
        attempt INTEGER NOT NULL,state TEXT NOT NULL,next_at_ms INTEGER NOT NULL)`,
		`CREATE INDEX IF NOT EXISTS cronjob_pending ON cronjob_run_shards(next_at_ms,id) WHERE next_at_ms>0`,
		`CREATE UNIQUE INDEX IF NOT EXISTS cronjob_shards ON cronjob_run_shards(run_id,executor_index)`,
		`CREATE TABLE IF NOT EXISTS cronjob_run_attempts(id TEXT PRIMARY KEY,run_id TEXT NOT NULL,detail BLOB NOT NULL)`,
		`CREATE INDEX IF NOT EXISTS cronjob_attempts ON cronjob_run_attempts(run_id,id)`,
	)
}

func eq(column string, v any) db.Where {
	return db.Where{Column: column, Value: v, Comparison: db.Equal}
}
func compare(column string, op db.Comparison, v any) db.Where {
	return db.Where{Column: column, Comparison: op, Value: v}
}
func limit(n uint32) *uint32    { return &n }
func asc(col string) []db.Order { return []db.Order{{Column: col}} }

var errStale = errors.New("cronjob: scheduler term superseded")

// All mutations are short. Under REPEATABLE READ the shared revision update
// forces racing writers to retry from a fresh snapshot, including on takeover.
// Term zero is for admin writes. Neither discovery nor RPC is inside a retry.
func (s *Server) write(ctx context.Context, term int64, fn func(*db.Tx) error) error {
	return s.db.Transact(ctx, false, func(tx *db.Tx) error {
		st, err := db.First[model.SchedulerState](ctx, tx, eq("id", "scheduler"))
		if err != nil {
			return err
		}
		if st == nil {
			return errors.New("missing scheduler state")
		}
		if term != 0 && st.Term != term {
			return errStale
		}
		if _, err = tx.Update(ctx, st, db.Set{"revision": st.Revision + 1}, eq("id", st.Id)); err != nil {
			return err
		}
		return fn(tx)
	})
}

func (s *Server) elect(ctx context.Context, term int64) error {
	if term <= 0 {
		return errStale
	}
	result, err := s.db.Update(ctx, &model.SchedulerState{}, db.Set{"term": term}, eq("id", "scheduler"), compare("term", db.Less, term))
	if err != nil {
		return err
	}
	if result.RowsAffected != 1 {
		return errStale
	}
	return nil
}

func readJob(row *model.Job) (*pb.Job, error) {
	if row == nil {
		return nil, notFound()
	}
	job := new(pb.Job)
	if err := proto.Unmarshal(row.Config, job); err != nil {
		return nil, err
	}
	job.NextRunAtMs = row.NextRunAtMs
	job.ActiveRunId, job.LastRunId = row.ActiveRunId, row.LastRunId
	return job, nil
}

func getJob(ctx context.Context, q db.Selector, key string) (*pb.Job, error) {
	row, err := db.First[model.Job](ctx, q, eq("job_key", key))
	if err != nil {
		return nil, err
	}
	return readJob(row)
}

func loadRun(ctx context.Context, q db.Selector, w db.Where) (*pb.Run, error) {
	row, err := db.First[model.Run](ctx, q, w)
	if err != nil || row == nil {
		return nil, err
	}
	r := new(pb.Run)
	return r, proto.Unmarshal(row.Detail, r)
}

func getRun(ctx context.Context, q db.Selector, id string) (*pb.Run, error) {
	r, err := loadRun(ctx, q, eq("run_id", id))
	if err == nil && r == nil {
		return nil, notFound()
	}
	return r, err
}

func saveRun(ctx context.Context, tx *db.Tx, r *pb.Run) error {
	detail, err := proto.Marshal(r)
	if err != nil {
		return err
	}
	if _, err = tx.Update(ctx, &model.Run{}, db.Set{"state": r.State, "detail": detail}, eq("run_id", r.RunId)); err != nil {
		return err
	}
	if r.State == succeeded || r.State == failed || r.State == timedOut {
		_, err = tx.Update(ctx, &model.Job{}, db.Set{"active_run_id": ""}, eq("job_key", r.Job.JobKey), eq("active_run_id", r.RunId))
	}
	return err
}

func createRun(ctx context.Context, tx *db.Tx, r *pb.Run, key string, next int64) error {
	job := r.Job
	patch := db.Set{"last_run_id": r.RunId}
	if r.Trigger == "scheduled" {
		patch["next_run_at_ms"] = next
	}
	if job.ActiveRunId != "" {
		r.State = skipped
		r.Summary = "上一轮仍未结束 " + job.ActiveRunId
	} else {
		r.State = pending
		patch["active_run_id"] = r.RunId
	}
	detail, err := proto.Marshal(r)
	if err != nil {
		return err
	}
	if _, err = tx.Insert(ctx, &model.Run{RunId: r.RunId, TriggerKey: key, JobKey: job.JobKey, TriggerKind: r.Trigger, CreatedAtMs: r.CreatedAtMs, State: r.State, Detail: detail}); err != nil {
		return err
	}
	if _, err = tx.Update(ctx, &model.Job{}, patch, eq("job_key", job.JobKey)); err != nil {
		return err
	}
	if r.State == skipped {
		return nil
	}
	for i := range job.ExecutorCount {
		shard := &model.Shard{Id: fmt.Sprintf("%s/%04d", r.RunId, i), RunId: r.RunId, ExecutorIndex: int64(i), State: pending, NextAtMs: r.CreatedAtMs}
		if _, err = tx.Insert(ctx, shard); err != nil {
			return err
		}
	}
	return nil
}
