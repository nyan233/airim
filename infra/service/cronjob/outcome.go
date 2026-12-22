package main

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	"github.com/nyan233/airim/infra/service/cronjob/client/model"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
	"google.golang.org/protobuf/proto"
)

type outcome struct {
	state      string
	start, end int64
	result     string
	err        *pb.Status
}

func system(message string) *pb.Status {
	return &pb.Status{Source: ServiceName, Code: rpcerror.SystemError, Message: message}
}

func summary(text string) string {
	text = strings.ToValidUTF8(text, "")
	if len(text) <= 1024 {
		return text
	}
	return strings.ToValidUTF8(text[:1024], "") + "…"
}

func invoke(ctx context.Context, r *pb.Run, a *pb.Attempt, node rpc.Node) outcome {
	until := a.DispatchedAtMs + int64(r.Job.TimeoutSeconds)*1000
	if node.Address == "" {
		return outcome{state: timedOut, err: system("等待执行节点超时")}
	}
	call, cancel := context.WithDeadline(rpc.WithHeaders(ctx, rpc.Headers{ReqID: a.RequestId, FromService: ServiceName}), time.UnixMilli(until))
	defer cancel()
	input := &pb.ExecuteRequest{JobKey: r.Job.JobKey, JobType: r.Job.JobType, RunId: r.RunId, ScheduledAtMs: r.ScheduledAtMs,
		Params: r.Params, ExecutorIndex: a.ExecutorIndex, ExecutorCount: r.Job.ExecutorCount, Attempt: a.Attempt, DeadlineMs: until}
	out := new(pb.ExecuteResponse)
	err := rpc.Call(call, node.Address, a.Service, "ExecuteCronJob", input, out)
	if err != nil {
		var remote *rpc.RemoteError
		if errors.As(err, &remote) {
			st := remote.Status()
			st.Message = summary(st.Message)
			return outcome{state: failed, err: st, start: out.StartedAtMs, end: out.FinishedAtMs}
		}
		return outcome{state: unknown, err: system("执行 RPC 未收到确定结果")}
	}
	if out.Status == nil || out.StartedAtMs <= 0 || out.FinishedAtMs < out.StartedAtMs {
		return outcome{state: unknown, err: system("执行器未返回完整回执")}
	}
	return outcome{state: succeeded, start: out.StartedAtMs, end: out.FinishedAtMs, result: summary(out.Result)}
}

func (s *Server) complete(ctx context.Context, term int64, shard model.Shard, result outcome) error {
	return s.write(ctx, term, func(tx *db.Tx) error {
		current, err := db.First[model.Shard](ctx, tx, eq("id", shard.Id))
		if err != nil {
			return err
		}
		if current == nil || current.State != running || current.Attempt != shard.Attempt {
			return nil
		}
		r, err := getRun(ctx, tx, shard.RunId)
		if err != nil {
			return err
		}
		row, err := db.First[model.Attempt](ctx, tx, eq("id", attemptID(shard)))
		if err != nil {
			return err
		}
		if row == nil {
			return errors.New("missing execution attempt")
		}
		a := new(pb.Attempt)
		if err = proto.Unmarshal(row.Detail, a); err != nil {
			return err
		}
		a.State, a.Result, a.Error = result.state, result.result, result.err
		a.StartedAtMs, a.FinishedAtMs = result.start, result.end
		if result.start > 0 && result.end >= result.start {
			a.DurationMs = result.end - result.start
		}
		data, err := proto.Marshal(a)
		if err != nil {
			return err
		}
		if _, err = tx.Update(ctx, row, db.Set{"detail": data}, eq("id", row.Id)); err != nil {
			return err
		}
		state, next := result.state, int64(0)
		if state == unknown && catalog[r.Job.JobType].spec.GetRetrySafe() && current.Attempt < 3 {
			state, next = pending, s.now().Add(time.Duration(current.Attempt)*time.Second).UnixMilli()
		}
		if _, err = tx.Update(ctx, current, db.Set{"state": state, "next_at_ms": next}, eq("id", current.Id)); err != nil {
			return err
		}
		if result.start > 0 && (r.StartedAtMs == 0 || r.StartedAtMs > result.start) {
			r.StartedAtMs = result.start
		}
		var parts []model.Shard
		if err = tx.Select(ctx, &parts, db.Query{Where: []db.Where{eq("run_id", r.RunId)}}); err != nil {
			return err
		}
		r.State, r.Succeeded = aggregate(parts)
		r.Summary = fmt.Sprintf("%d/%d 分片成功", r.Succeeded, r.Job.ExecutorCount)
		if r.State != running && r.State != unknown {
			r.FinishedAtMs = s.now().UnixMilli()
			if r.StartedAtMs > 0 {
				r.DurationMs = max(0, r.FinishedAtMs-r.StartedAtMs)
			}
		}
		return saveRun(ctx, tx, r)
	})
}

func aggregate(shards []model.Shard) (string, int32) {
	counts := make(map[string]int32)
	for _, shard := range shards {
		counts[shard.State]++
	}
	switch {
	case counts[running]+counts[pending] > 0:
		return running, counts[succeeded]
	case counts[unknown] > 0:
		return unknown, counts[succeeded]
	case counts[failed] > 0:
		return failed, counts[succeeded]
	case counts[timedOut] > 0:
		return timedOut, counts[succeeded]
	default:
		return succeeded, counts[succeeded]
	}
}

// Resolution is a separate audit decision. Keep the original ambiguous
// attempt intact and never turn a confirmed failure into a success.
func (s *Server) resolve(ctx context.Context, req *pb.Request) (*pb.Response, error) {
	if req.State != failed && req.State != succeeded {
		return nil, invalid("请选择核对结果")
	}
	out := new(pb.Response)
	err := s.write(ctx, 0, func(tx *db.Tx) error {
		r, err := getRun(ctx, tx, req.RunId)
		if err != nil {
			return err
		}
		if r.State != unknown {
			return conflict()
		}
		if _, err = tx.Update(ctx, &model.Shard{}, db.Set{"state": req.State}, eq("run_id", r.RunId), eq("state", unknown)); err != nil {
			return err
		}
		var parts []model.Shard
		if err = tx.Select(ctx, &parts, db.Query{Where: []db.Where{eq("run_id", r.RunId)}}); err != nil {
			return err
		}
		r.State, r.Succeeded = aggregate(parts)
		r.ResolvedBy, r.Resolution, r.ResolvedAtMs = req.ActorId, req.Reason, s.now().UnixMilli()
		r.Summary = fmt.Sprintf("人工核对 %d/%d 分片成功", r.Succeeded, r.Job.ExecutorCount)
		out.Run = r
		return saveRun(ctx, tx, r)
	})
	return out, err
}
