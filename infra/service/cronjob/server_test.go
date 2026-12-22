package main

import (
	"context"
	"errors"
	"slices"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/cronjob/client/model"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestFiveFieldSchedule(t *testing.T) {
	for _, v := range []struct{ expr, zone, from, next string }{
		{"*/30 * * * *", "UTC", "2026-12-21T06:00:00Z", "2026-12-21T06:30:00Z"},
		{"0 9 * * MON-FRI", "Asia/Shanghai", "2026-12-18T01:00:00Z", "2026-12-21T01:00:00Z"},
		{"0 0 1 * 7", "UTC", "2026-12-22T00:00:00Z", "2026-12-27T00:00:00Z"},
		{"0 0 * * 5-7/2", "UTC", "2026-12-25T00:00:00Z", "2026-12-27T00:00:00Z"},
		{"0 0 1 jan,jun *", "UTC", "2026-12-22T00:00:00Z", "2027-01-01T00:00:00Z"},
		{"30 2 * * *", "America/New_York", "2026-03-08T06:00:00Z", "2026-03-09T06:30:00Z"},
		{"30 1 * * *", "America/New_York", "2026-11-01T05:30:00Z", "2026-11-01T06:30:00Z"},
	} {
		from, _ := time.Parse(time.RFC3339, v.from)
		times, err := preview(v.expr, v.zone, from)
		if err != nil || len(times) != 5 || time.UnixMilli(times[0]).UTC().Format(time.RFC3339) != v.next {
			t.Errorf("%s: %v %v", v.expr, times, err)
		}
	}
	for _, expr := range []string{"* * * * * *", "@every 30s", "@hourly", "* * * * * ls", "60 * * * *", "0 0 31 2 *", "* * * * ?", "0 0 * * 6-7/0", "* * * * 8", "0, * * * *"} {
		if _, err := preview(expr, "UTC", time.Now()); err == nil {
			t.Errorf("accepted %q", expr)
		}
	}
}

func TestRPCBoundaries(t *testing.T) {
	s := &Server{now: time.Now}
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "gateway"})
	if _, err := s.Manage(ctx, &pb.Request{Action: "list", ActorId: 3}); err == nil {
		t.Fatal("gateway reached admin-only management")
	}
	for _, raw := range []string{"[]", "null", "{} trailing", `{"token":"secret"}`, `{"label":1}`} {
		if err := validateParams(probe, raw); err == nil {
			t.Errorf("accepted invalid params %s", raw)
		}
	}
	req := &pb.ExecuteRequest{JobType: probe, RunId: "run", JobKey: "example", Attempt: 1, ExecutorCount: 1,
		DeadlineMs: time.Now().Add(time.Minute).UnixMilli(), Params: "{}"}
	if _, err := s.ExecuteCronJob(ctx, req); err == nil {
		t.Fatal("gateway reached internal executor")
	}
	ctx = rpc.WithHeaders(ctx, rpc.Headers{FromService: "cronjob"})
	out, err := s.ExecuteCronJob(ctx, req)
	if err != nil || out.RPCError() != nil || out.StartedAtMs == 0 || out.FinishedAtMs < out.StartedAtMs {
		t.Fatal(out, err)
	}
	req.Params = "null"
	out, err = s.ExecuteCronJob(ctx, req)
	var remote *rpc.RemoteError
	if err != nil || !errors.As(out.RPCError(), &remote) || remote.Source != ServiceName || remote.Code != int32(pb.ErrorCode_CRONJOB_INVALID_ARGUMENT) {
		t.Fatal("typed executor error", out, err)
	}
	req.ExecutorIndex = 1
	if _, err := s.ExecuteCronJob(ctx, req); err == nil {
		t.Fatal("accepted out-of-range shard")
	}
}

func testServer(t *testing.T) (*Server, context.Context) {
	t.Helper()
	dbtest.Isolate(t)
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "admin", ReqID: "test"})
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = orm.Close() })
	s := &Server{db: orm, now: time.Now}
	if err = s.migrate(ctx); err != nil {
		t.Fatal(err)
	}
	if err = s.elect(ctx, 1); err != nil {
		t.Fatal(err)
	}
	return s, ctx
}

func testJob() *pb.Job {
	return &pb.Job{JobKey: "check", JobType: probe, CronExpr: "* * * * *", TimeZone: "UTC", TimeoutSeconds: 10, ExecutorCount: 3, Params: `{"label":"daily"}`, Enabled: true}
}

func TestConcurrentFirstBootAndSubmit(t *testing.T) {
	dbtest.Isolate(t)
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "admin"})
	var replicas [3]*Server
	for i := range replicas {
		orm, err := db.Open(ctx)
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() { _ = orm.Close() })
		replicas[i] = &Server{db: orm, now: time.Now}
	}
	start := make(chan struct{})
	ready := make(chan error, len(replicas))
	for _, s := range replicas {
		go func() {
			<-start
			ready <- s.migrate(ctx)
		}()
	}
	close(start)
	for range replicas {
		if err := <-ready; err != nil {
			t.Error(err)
		}
	}
	if t.Failed() {
		return
	}
	job := testJob()
	if _, err := replicas[0].Manage(ctx, &pb.Request{Action: "save", Job: job, ActorId: 9, Reason: "setup"}); err != nil {
		t.Fatal(err)
	}
	submitted := make(chan string, len(replicas))
	for _, s := range replicas {
		go func() {
			out, err := s.Manage(ctx, &pb.Request{Action: "run", ActorId: 9, JobKey: job.JobKey, Reason: "retry", ExpectedVersion: 1, OperationId: "same"})
			if err != nil {
				t.Error(err)
			}
			submitted <- out.GetRun().GetRunId()
		}()
	}
	var id string
	for range replicas {
		got := <-submitted
		if got == "" || (id != "" && got != id) {
			t.Errorf("duplicate runs %s and %s", id, got)
		}
		id = got
	}
}

func TestPostgresRunsAndFailover(t *testing.T) {
	s, ctx := testServer(t)
	now := time.Date(2026, 12, 22, 2, 0, 0, 0, time.UTC)
	s.now = func() time.Time { return now }
	call := func(r *pb.Request) *pb.Response {
		t.Helper()
		r.ActorId = 3
		r.Reason = "test"
		res, e := s.Manage(ctx, r)
		if e != nil {
			t.Fatal(r.Action, e)
		}
		return res
	}
	job := call(&pb.Request{Action: "save", Job: testJob()}).Job
	if job.Version != 1 || job.NextRunAtMs != now.Add(time.Minute).UnixMilli() {
		t.Fatal(job)
	}
	if _, err := s.save(ctx, &pb.Request{Job: testJob()}); err == nil {
		t.Fatal("duplicate create")
	}
	req := &pb.Request{Action: "run", OperationId: "once", JobKey: job.JobKey, ExpectedVersion: 1, Params: `{"label":"once"}`}
	run := call(req).Run
	if run.RunId == "" || call(req).Run.RunId != run.RunId || run.Params != req.Params {
		t.Fatal("manual idempotency")
	}
	changed := proto.CloneOf(req)
	changed.Params = "{}"
	if _, err := s.Manage(ctx, changed); err == nil {
		t.Fatal("same operation id with different params")
	}
	now = now.Add(3 * time.Minute)
	if err := s.plan(ctx, 1); err != nil {
		t.Fatal(err)
	}
	if err := s.plan(ctx, 1); err != nil {
		t.Fatal(err)
	}
	runs := call(&pb.Request{Action: "runs"}).Runs
	if len(runs) != 2 || runs[0].State != skipped || runs[0].MissedCount != 2 || runs[0].ScheduledAtMs != now.UnixMilli() {
		t.Fatal(runs)
	}
	// A second visit to a committed minute advances the cursor only.
	if _, err := s.db.Update(ctx, &model.Job{}, db.Set{"next_run_at_ms": now.UnixMilli()}, eq("job_key", job.JobKey)); err != nil {
		t.Fatal(err)
	}
	if err := s.plan(ctx, 1); err != nil || len(call(&pb.Request{Action: "runs"}).Runs) != 2 ||
		call(&pb.Request{Action: "list"}).Jobs[0].NextRunAtMs != now.Add(time.Minute).UnixMilli() {
		t.Fatal("incorrect repeated minute", err)
	}
	var shards []model.Shard
	if err := s.db.Select(ctx, &shards, db.Query{Where: []db.Where{eq("run_id", run.RunId)}, Order: asc("id")}); err != nil || len(shards) != 3 {
		t.Fatal(err, len(shards))
	}
	for i := range shards {
		if _, e := s.claim(ctx, 1, &shards[i], run, rpc.Node{ID: "node"}); e != nil {
			t.Fatal(e)
		}
	}
	if err := s.elect(ctx, 2); err != nil {
		t.Fatal(err)
	}
	if err := s.complete(ctx, 1, shards[0], outcome{state: succeeded}); !errors.Is(err, errStale) {
		t.Fatal("old leader", err)
	}
	if err := s.complete(ctx, 2, shards[0], outcome{state: unknown}); err != nil {
		t.Fatal(err)
	}
	if a, err := s.claim(ctx, 2, &shards[0], run, rpc.Node{ID: "new"}); err != nil || a.Attempt != 2 {
		t.Fatal(a, err)
	}
	for _, shard := range shards {
		if err := s.complete(ctx, 2, shard, outcome{state: succeeded, start: now.UnixMilli(), end: now.UnixMilli()}); err != nil {
			t.Fatal(err)
		}
	}
	detail := call(&pb.Request{Action: "detail", OperationId: "once"}).Run
	if detail.State != succeeded || detail.Succeeded != 3 || len(detail.Attempts) != 4 || detail.Attempts[0].State != unknown {
		t.Fatal(detail)
	}
	old := shards[0]
	old.Attempt = 1
	if err := s.complete(ctx, 2, old, outcome{state: failed}); err != nil {
		t.Fatal(err)
	}
	job.Enabled = false
	job.Params = "{}"
	call(&pb.Request{Action: "save", Job: job, ExpectedVersion: 1})
	if got := call(req).Run; got.Job.Params != testJob().Params || got.State != succeeded {
		t.Fatal("snapshot or dedup changed", got)
	}
	req.OperationId = "paused"
	req.ExpectedVersion = 2
	if got := call(req).Run; got.Job.Enabled || got.Job.NextRunAtMs != 0 {
		t.Fatal("paused trigger", got)
	}
	if list := call(&pb.Request{Action: "list", State: "paused"}); len(list.Jobs) != 1 || len(list.Types) == 0 || list.Jobs[0].LastRunState != pending {
		t.Fatal(list)
	}
	first := call(&pb.Request{Action: "runs", Limit: 1})
	second := call(&pb.Request{Action: "runs", Cursor: first.NextCursor})
	if len(second.Runs) != 2 || slices.ContainsFunc(second.Runs, func(v *pb.Run) bool { return v.RunId == first.Runs[0].RunId }) {
		t.Fatal("page order")
	}
}

func TestUnknownResolutionAndArchive(t *testing.T) {
	s, ctx := testServer(t)
	now := time.Now()
	s.now = func() time.Time { return now }
	job := testJob()
	job.ExecutorCount = 1
	request := func(r *pb.Request) *pb.Response {
		t.Helper()
		r.ActorId, r.Reason = 8, "verified"
		res, err := s.Manage(ctx, r)
		if err != nil {
			t.Fatal(err)
		}
		return res
	}
	job = request(&pb.Request{Action: "save", Job: job}).Job
	now = time.UnixMilli(job.NextRunAtMs)
	if err := s.plan(ctx, 1); err != nil {
		t.Fatal(err)
	}
	run := request(&pb.Request{Action: "runs"}).Runs[0]
	if run.State != pending || run.Trigger != "scheduled" {
		t.Fatal(run)
	}
	for i := 1; i <= 3; i++ {
		row, err := db.First[model.Shard](ctx, s.db, eq("run_id", run.RunId))
		if err != nil || row == nil {
			t.Fatal(row, err)
		}
		now = time.UnixMilli(row.NextAtMs)
		a, err := s.claim(ctx, 1, row, run, rpc.Node{ID: "worker"})
		if err != nil || a.GetAttempt() != int32(i) {
			t.Fatal(a, err)
		}
		if err = s.complete(ctx, 1, *row, outcome{state: unknown, err: system("missing reply")}); err != nil {
			t.Fatal(err)
		}
	}
	if _, err := s.manual(ctx, &pb.Request{ActorId: 8, JobKey: job.JobKey, ExpectedVersion: 1, OperationId: "blocked"}); err == nil {
		t.Fatal("unresolved run must prevent overlap")
	}
	request(&pb.Request{Action: "resolve", RunId: run.RunId, State: succeeded})
	job.Archived = true
	request(&pb.Request{Action: "save", Job: job, ExpectedVersion: 1})
	if len(request(&pb.Request{Action: "list"}).Jobs) != 0 || len(request(&pb.Request{Action: "list", State: "archived"}).Jobs) != 1 {
		t.Fatal("archive filter")
	}
	got := request(&pb.Request{Action: "detail", RunId: run.RunId}).Run
	if got.State != succeeded || got.ResolvedBy != 8 || got.Resolution != "verified" || got.Job.Archived ||
		len(got.Attempts) != 3 || got.Attempts[2].State != unknown || got.FinishedAtMs != 0 {
		t.Fatal("manual resolution rewrote execution history", got)
	}
}
