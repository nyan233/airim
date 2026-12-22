package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"sync"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/master"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/cronjob/client/model"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
	"google.golang.org/protobuf/proto"
)

const parallelism = 16

func due(col string, now int64) []db.Where {
	return []db.Where{compare(col, db.Greater, int64(0)), compare(col, db.LessOrEqual, now)}
}

// Materialize the latest missed point only. The due time and the run are
// committed together; advancing the cursor never edits the job's version.
func (s *Server) plan(ctx context.Context, term int64) error {
	now := s.now().UTC()
	var jobs []model.Job
	if err := s.db.Select(ctx, &jobs, db.Query{Where: due("next_run_at_ms", now.UnixMilli()), Order: asc("next_run_at_ms"), Limit: limit(50)}); err != nil {
		return err
	}
	for i := range jobs {
		job, err := readJob(&jobs[i])
		if err != nil {
			return err
		}
		p, err := schedule(job.CronExpr, job.TimeZone)
		if err != nil {
			return err
		}
		at := time.UnixMilli(job.NextRunAtMs).UTC()
		next := p.Next(at)
		var missed int64
		for !next.IsZero() && !next.After(now) {
			if ctx.Err() != nil {
				return ctx.Err()
			}
			at, next = next, p.Next(next)
			missed++
		}
		if next.IsZero() {
			return invalid("无法计算下一次计划时间")
		}
		id := runID(now.UnixMilli())
		err = s.write(ctx, term, func(tx *db.Tx) error {
			current, e := getJob(ctx, tx, job.JobKey)
			if e != nil {
				return e
			}
			if !current.Enabled || current.Version != job.Version || current.NextRunAtMs != job.NextRunAtMs {
				return nil
			}
			r := &pb.Run{Job: current, RunId: id, Trigger: "scheduled", ScheduledAtMs: at.UnixMilli(), CreatedAtMs: now.UnixMilli(),
				RequestId: id, Params: current.Params, MissedCount: missed}
			if missed > 0 {
				r.MissedFromMs = job.NextRunAtMs
			}
			key := fmt.Sprintf("scheduled/%s/%d", job.JobKey, r.ScheduledAtMs)
			// A clock correction followed by a config save can revisit a
			// previously committed minute. Advance past it without replay.
			existing, e := loadRun(ctx, tx, eq("trigger_key", key))
			if e != nil {
				return e
			}
			if existing != nil {
				_, e = tx.Update(ctx, &model.Job{}, db.Set{"next_run_at_ms": next.UnixMilli()}, eq("job_key", job.JobKey))
				return e
			}
			return createRun(ctx, tx, r, key, next.UnixMilli())
		})
		if err != nil {
			return err
		}
	}
	return nil
}

func (s *Server) lead(ctx context.Context, t *master.Term) error {
	term := int64(t.Number)
	if err := s.elect(ctx, term); err != nil {
		return err
	}
	ctx, cancel := context.WithCancel(ctx)
	var wg sync.WaitGroup
	defer wg.Wait()
	defer cancel()
	// A single event loop owns the slots. Never wait for business RPCs here.
	busy := make(map[string]bool)
	done := make(chan string, parallelism)
	tick := time.NewTicker(time.Second)
	defer tick.Stop()
	scan := func() error {
		if err := s.plan(ctx, term); err != nil {
			if errors.Is(err, errStale) || !t.Valid() {
				return err
			}
			// Keep draining already accepted work if an individual plan fails.
			slog.WarnContext(ctx, "cronjob plan", "error", err)
		}
		if len(busy) >= parallelism {
			return nil
		}
		var rows []model.Shard
		now := s.now().UnixMilli()
		err := s.db.Select(ctx, &rows, db.Query{Where: due("next_at_ms", now), Order: []db.Order{{Column: "next_at_ms"}, {Column: "id"}}, Limit: limit(128)})
		if err != nil {
			return err
		}
		nodes := make(map[string][]rpc.Node)
		runs := make(map[string]*pb.Run)
		for _, row := range rows {
			if len(busy) >= parallelism || !t.Valid() {
				break
			}
			if row.State == running {
				// The previous dispatcher may have crashed after a successful
				// remote commit. Do not infer failure from a missing response.
				if err = s.complete(ctx, term, row, outcome{state: unknown, err: system("执行回执丢失")}); err != nil {
					return err
				}
				continue
			}
			r := runs[row.RunId]
			if r == nil {
				r, err = getRun(ctx, s.db, row.RunId)
				if err != nil {
					return err
				}
				runs[row.RunId] = r
			}
			spec := catalog[r.Job.JobType].spec
			if spec == nil {
				// During a rolling update an older leader may not know a
				// newly registered job type. Leave it queued for the new binary.
				continue
			}
			targets, found := nodes[spec.Service]
			if !found {
				lookup, stop := context.WithTimeout(ctx, 2*time.Second)
				targets, err = rpc.Discover(lookup, spec.Service)
				stop()
				if err != nil {
					slog.WarnContext(ctx, "cronjob discovery failed", "target", spec.Service, "error", err)
				}
				nodes[spec.Service] = targets
			}
			var node rpc.Node
			if len(targets) > 0 {
				node = targets[(int(row.ExecutorIndex)+int(row.Attempt))%len(targets)]
			} else if now < row.NextAtMs+int64(r.Job.TimeoutSeconds)*1000 {
				continue
			}
			slot := row.RunId + "/" + node.ID
			if busy[slot] || !t.Valid() {
				continue
			}
			attempt, err := s.claim(ctx, term, &row, r, node)
			if err != nil {
				return err
			}
			if attempt == nil {
				continue
			}
			busy[slot] = true
			wg.Go(func() {
				defer func() { done <- slot }()
				if !t.Valid() {
					return
				}
				result := invoke(ctx, r, attempt, node)
				if !t.Valid() {
					return
				}
				if e := s.complete(ctx, term, row, result); e != nil && ctx.Err() == nil {
					slog.ErrorContext(ctx, "cronjob save outcome", "run_id", row.RunId, "error", e)
				}
			})
		}
		return nil
	}
	for t.Valid() {
		if err := scan(); err != nil && ctx.Err() == nil {
			if errors.Is(err, errStale) {
				return err
			}
			slog.WarnContext(ctx, "cronjob scheduling pass", "error", err)
		}
		select {
		case <-ctx.Done():
			return ctx.Err()
		case slot := <-done:
			delete(busy, slot)
		case <-tick.C:
		}
	}
	return ctx.Err()
}

func attemptID(shard model.Shard) string { return fmt.Sprintf("%s/%04d", shard.Id, shard.Attempt) }

func (s *Server) claim(ctx context.Context, term int64, shard *model.Shard, snapshot *pb.Run, node rpc.Node) (*pb.Attempt, error) {
	var a *pb.Attempt
	expected := shard.Attempt
	err := s.write(ctx, term, func(tx *db.Tx) error {
		a = nil
		current, err := db.First[model.Shard](ctx, tx, eq("id", shard.Id))
		if err != nil {
			return err
		}
		if current == nil || current.State != pending || current.Attempt != expected {
			return nil
		}
		r, err := getRun(ctx, tx, shard.RunId)
		if err != nil {
			return err
		}
		now := s.now().UnixMilli()
		current.Attempt++
		current.State = running
		current.NextAtMs = now + int64(snapshot.Job.TimeoutSeconds)*1000 + 1000
		if _, err = tx.Update(ctx, current, db.Set{"attempt": current.Attempt, "state": running, "next_at_ms": current.NextAtMs}, eq("id", current.Id)); err != nil {
			return err
		}
		a = &pb.Attempt{ExecutorIndex: int32(current.ExecutorIndex), Attempt: int32(current.Attempt), Service: catalog[r.Job.JobType].spec.Service,
			State: running, NodeId: node.ID, Term: term, DispatchedAtMs: now, RequestId: attemptID(*current)}
		data, err := proto.Marshal(a)
		if err != nil {
			return err
		}
		if _, err = tx.Insert(ctx, &model.Attempt{Id: attemptID(*current), RunId: r.RunId, Detail: data}); err != nil {
			return err
		}
		*shard = *current
		r.State = running
		return saveRun(ctx, tx, r)
	})
	return a, err
}
