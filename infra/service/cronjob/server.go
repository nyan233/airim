package main

import (
	"context"
	"crypto/rand"
	"fmt"
	"regexp"
	"slices"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/cronjob/client/model"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
	"google.golang.org/protobuf/proto"
)

type Server struct {
	db  *db.ORM
	now func() time.Time
}

const (
	pending   = "PENDING"
	running   = "RUNNING"
	skipped   = "SKIPPED"
	succeeded = "SUCCEEDED"
	failed    = "FAILED"
	timedOut  = "TIMED_OUT"
	unknown   = "UNKNOWN"
)

func rpcResult[T any, P interface {
	*T
	SetStatus(*pb.Status)
}](ctx context.Context, r P, err error) (P, error) {
	if err == nil {
		return r, nil
	}
	r = new(T)
	r.SetStatus(rpc.PublicError(ctx, ServiceName, err).Status())
	return r, nil
}
func reject(code pb.ErrorCode, message string) error {
	return &rpc.RemoteError{Source: ServiceName, Code: int32(code), Message: message}
}
func invalid(msg string) error { return reject(pb.ErrorCode_CRONJOB_INVALID_ARGUMENT, msg) }
func forbidden() error         { return reject(pb.ErrorCode_CRONJOB_FORBIDDEN, "调用来源无效") }
func notFound() error {
	return reject(pb.ErrorCode_CRONJOB_NOT_FOUND, "任务或运行记录不存在")
}
func conflict() error {
	return reject(pb.ErrorCode_CRONJOB_VERSION_CONFLICT, "任务已变更，请刷新后核对配置")
}

var identifier = regexp.MustCompile(`^[a-zA-Z0-9_][a-zA-Z0-9_.-]{0,127}$`)

func (s *Server) Manage(ctx context.Context, req *pb.Request) (*pb.Response, error) {
	if rpc.HeadersFromContext(ctx).FromService != "admin" || req.GetActorId() <= 0 {
		return nil, forbidden()
	}
	if req.Limit > 50 || len(req.Cursor) > 128 {
		return nil, invalid("分页范围无效")
	}
	if req.Limit == 0 {
		req.Limit = 20
	}
	switch req.Action {
	case "list":
		return s.list(ctx, req)
	case "preview":
		times, err := preview(req.Job.GetCronExpr(), req.Job.GetTimeZone(), s.now())
		return &pb.Response{PreviewMs: times}, err
	case "runs":
		return s.history(ctx, req)
	case "detail":
		return s.detail(ctx, req)
	case "save", "run", "resolve":
		if strings.TrimSpace(req.Reason) == "" || len(req.Reason) > 512 {
			return nil, invalid("请填写操作原因（最长 512 字节）")
		}
	default:
		return nil, invalid("未知操作")
	}
	switch req.Action {
	case "save":
		return s.save(ctx, req)
	case "run":
		return s.manual(ctx, req)
	default:
		return s.resolve(ctx, req)
	}
}

func (s *Server) save(ctx context.Context, req *pb.Request) (*pb.Response, error) {
	now := s.now()
	input := req.Job
	if !identifier.MatchString(input.GetJobKey()) || req.ExpectedVersion < 0 {
		return nil, invalid("任务标识须为 1–128 位字母、数字、下划线、点或短横线")
	}
	def, ok := catalog[input.JobType]
	if !ok || input.ExecutorCount < 1 || input.ExecutorCount > def.spec.MaxExecutors {
		return nil, invalid("任务类型或执行器数量无效")
	}
	if input.TimeoutSeconds < 1 || input.TimeoutSeconds > 3600 {
		return nil, invalid("超时必须在 1–3600 秒之间")
	}
	params := strings.TrimSpace(input.Params)
	if params == "" {
		params = "{}"
	}
	if err := validateParams(input.JobType, params); err != nil {
		return nil, err
	}
	zone := input.TimeZone
	if zone == "" {
		zone = "UTC"
	}
	times, err := preview(input.CronExpr, zone, now)
	if err != nil {
		return nil, err
	}
	job := &pb.Job{JobKey: input.JobKey, JobType: input.JobType, CronExpr: strings.TrimSpace(input.CronExpr), ExecutorCount: input.ExecutorCount,
		Params: params, TimeZone: zone, TimeoutSeconds: input.TimeoutSeconds, Enabled: input.Enabled && !input.Archived, Archived: input.Archived,
		Version: req.ExpectedVersion + 1, UpdatedBy: req.ActorId, UpdatedAtMs: now.UnixMilli()}
	if job.Enabled {
		job.NextRunAtMs = times[0]
	}
	data, err := proto.Marshal(job)
	if err != nil {
		return nil, err
	}
	err = s.write(ctx, 0, func(tx *db.Tx) error {
		row, e := db.First[model.Job](ctx, tx, eq("job_key", job.JobKey))
		if e != nil {
			return e
		}
		if row == nil {
			if req.ExpectedVersion != 0 || job.Archived {
				return conflict()
			}
			_, e = tx.Insert(ctx, &model.Job{JobKey: job.JobKey, JobType: job.JobType, Enabled: job.Enabled, NextRunAtMs: job.NextRunAtMs, Config: data})
			return e
		}
		old, e := readJob(row)
		if e != nil {
			return e
		}
		if old.Version != req.ExpectedVersion || old.Archived {
			return conflict()
		}
		if job.Archived && old.ActiveRunId != "" {
			return busy(old.ActiveRunId)
		}
		job.LastRunId, job.ActiveRunId = old.LastRunId, old.ActiveRunId
		_, e = tx.Update(ctx, row, db.Set{"config": data, "enabled": job.Enabled, "archived": job.Archived, "job_type": job.JobType, "next_run_at_ms": job.NextRunAtMs}, eq("job_key", job.JobKey))
		return e
	})
	return &pb.Response{Job: job}, err
}

func busy(run string) error                   { return reject(pb.ErrorCode_CRONJOB_BUSY, "已有运行未结束 "+run) }
func manualKey(actor int64, op string) string { return fmt.Sprintf("manual/%d/%s", actor, op) }
func runID(now int64) string                  { return fmt.Sprintf("%013d-%s", now, rand.Text()) }

func (s *Server) manual(ctx context.Context, req *pb.Request) (*pb.Response, error) {
	if !identifier.MatchString(req.OperationId) || !identifier.MatchString(req.JobKey) || req.ExpectedVersion <= 0 {
		return nil, invalid("请指定任务、版本和操作号")
	}
	key := manualKey(req.ActorId, req.OperationId)
	now := s.now().UnixMilli()
	id := runID(now)
	headers := rpc.HeadersFromContext(ctx)
	var r *pb.Run
	err := s.write(ctx, 0, func(tx *db.Tx) error {
		old, e := loadRun(ctx, tx, eq("trigger_key", key))
		if e != nil {
			return e
		}
		params := strings.TrimSpace(req.Params)
		if old != nil {
			if params == "" {
				params = old.Job.Params
			}
			if old.Job.JobKey != req.JobKey || old.Job.Version != req.ExpectedVersion || old.Params != params || old.Reason != req.Reason {
				return reject(pb.ErrorCode_CRONJOB_OPERATION_CONFLICT, "操作号已用于不同的运行请求")
			}
			r = old
			return nil
		}
		job, e := getJob(ctx, tx, req.JobKey)
		if e != nil {
			return e
		}
		if job.Version != req.ExpectedVersion || job.Archived {
			return conflict()
		}
		if job.ActiveRunId != "" {
			return busy(job.ActiveRunId)
		}
		if params == "" {
			params = job.Params
		}
		if e = validateParams(job.JobType, params); e != nil {
			return e
		}
		r = &pb.Run{RunId: id, Job: job, Trigger: "manual", CreatedAtMs: now, Params: params, ActorId: req.ActorId, OperationId: req.OperationId, Reason: req.Reason, RequestId: headers.ReqID}
		return createRun(ctx, tx, r, key, 0)
	})
	return &pb.Response{Run: r}, err
}

func (s *Server) list(ctx context.Context, req *pb.Request) (*pb.Response, error) {
	out := new(pb.Response)
	for _, def := range catalog {
		out.Types = append(out.Types, def.spec)
	}
	slices.SortFunc(out.Types, func(a, b *pb.JobType) int { return strings.Compare(a.JobType, b.JobType) })
	var w []db.Where
	if req.JobKey != "" {
		w = append(w, eq("job_key", req.JobKey))
	}
	if req.JobType != "" {
		w = append(w, eq("job_type", req.JobType))
	}
	if req.Cursor != "" {
		w = append(w, compare("job_key", db.Greater, req.Cursor))
	}
	switch req.State {
	case "archived":
		w = append(w, eq("archived", true))
	case "", "enabled", "paused":
		w = append(w, eq("archived", false))
		if req.State != "" {
			w = append(w, eq("enabled", req.State == "enabled"))
		}
	default:
		return nil, invalid("未知任务状态")
	}
	var rows []model.Job
	if err := s.db.Select(ctx, &rows, db.Query{Where: w, Order: asc("job_key"), Limit: limit(req.Limit + 1)}); err != nil {
		return nil, err
	}
	var ids []string
	byRun := make(map[string]*pb.Job)
	for i := range rows {
		if i == int(req.Limit) {
			out.NextCursor = rows[i-1].JobKey
			break
		}
		j, err := readJob(&rows[i])
		if err != nil {
			return nil, err
		}
		out.Jobs = append(out.Jobs, j)
		if j.LastRunId != "" {
			ids = append(ids, j.LastRunId)
			byRun[j.LastRunId] = j
		}
	}
	if len(ids) != 0 {
		var recent []model.Run
		q := db.Query{Columns: []string{"run_id", "state"}, Where: []db.Where{db.In("run_id", ids)}}
		if err := s.db.Select(ctx, &recent, q); err != nil {
			return nil, err
		}
		for _, row := range recent {
			byRun[row.RunId].LastRunState = row.State
		}
	}
	return out, nil
}

func (s *Server) history(ctx context.Context, req *pb.Request) (*pb.Response, error) {
	var w []db.Where
	if req.JobKey != "" {
		w = append(w, eq("job_key", req.JobKey))
	}
	if req.RunId != "" {
		w = append(w, eq("run_id", req.RunId))
	}
	if req.State != "" {
		w = append(w, eq("state", req.State))
	}
	if req.Trigger != "" {
		w = append(w, eq("trigger_kind", req.Trigger))
	}
	if req.FromMs > 0 {
		w = append(w, compare("created_at_ms", db.GreaterOrEqual, req.FromMs))
	}
	if req.ToMs > 0 {
		w = append(w, compare("created_at_ms", db.LessOrEqual, req.ToMs))
	}
	if req.Cursor != "" {
		w = append(w, compare("run_id", db.Less, req.Cursor))
	}
	var rows []model.Run
	if err := s.db.Select(ctx, &rows, db.Query{Where: w, Order: []db.Order{{Column: "run_id", Descending: true}}, Limit: limit(req.Limit + 1)}); err != nil {
		return nil, err
	}
	out := new(pb.Response)
	for i, row := range rows {
		if i == int(req.Limit) {
			out.NextCursor = rows[i-1].RunId
			break
		}
		r := new(pb.Run)
		if err := proto.Unmarshal(row.Detail, r); err != nil {
			return nil, err
		}
		out.Runs = append(out.Runs, r)
	}
	return out, nil
}

func (s *Server) detail(ctx context.Context, req *pb.Request) (*pb.Response, error) {
	w := eq("run_id", req.RunId)
	if req.OperationId != "" {
		w = eq("trigger_key", manualKey(req.ActorId, req.OperationId))
	}
	out := new(pb.Response)
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		r, err := loadRun(ctx, tx, w)
		if err != nil {
			return err
		}
		if r == nil {
			return notFound()
		}
		out.Run = r
		var rows []model.Attempt
		if err = tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("run_id", r.RunId)}, Order: asc("id")}); err != nil {
			return err
		}
		for _, row := range rows {
			a := new(pb.Attempt)
			if err = proto.Unmarshal(row.Detail, a); err != nil {
				return err
			}
			r.Attempts = append(r.Attempts, a)
		}
		return nil
	})
	return out, err
}
