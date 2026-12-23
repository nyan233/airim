package client

import (
	"context"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
)

// Handler executes one logical shard. Check job type, parameters and shard
// support here. Use (RunId, ExecutorIndex) to deduplicate business writes.
type Handler func(context.Context, *pb.ExecuteRequest) (string, error)

// Execute wraps a service's internal ExecuteCronJob method. It propagates the
// deadline and records actual handler times even for a typed business error.
// The result is stored in the admin run history and should contain no secrets.
func Execute(ctx context.Context, service string, req *pb.ExecuteRequest, handle Handler) (*pb.ExecuteResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "cronjob" {
		return nil, &rpc.RemoteError{Source: "cronjob", Code: int32(pb.ErrorCode_CRONJOB_FORBIDDEN), Message: "调用来源无效"}
	}
	if req.GetRunId() == "" || req.JobKey == "" || req.JobType == "" || req.Attempt < 1 ||
		req.ExecutorCount < 1 || req.ExecutorIndex < 0 || req.ExecutorIndex >= req.ExecutorCount ||
		req.DeadlineMs <= time.Now().UnixMilli() {
		return nil, &rpc.RemoteError{Source: "cronjob", Code: int32(pb.ErrorCode_CRONJOB_INVALID_ARGUMENT), Message: "执行请求无效或已过期"}
	}
	ctx, cancel := context.WithDeadline(ctx, time.UnixMilli(req.DeadlineMs))
	defer cancel()
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	out := &pb.ExecuteResponse{Status: &pb.Status{}, StartedAtMs: time.Now().UnixMilli()}
	result, err := handle(ctx, req)
	out.FinishedAtMs = time.Now().UnixMilli()
	if err != nil {
		out.Status = rpc.PublicError(ctx, service, err).Status()
	} else {
		out.Result = result
	}
	return out, nil
}

const (
	ExpireStreams = "message.expire_streams"
	ExpireUploads = "storage.expire_uploads"
	RecoverMedia  = "media.recover_uploads"
)

// Maintenance jobs own the full scan. They take no parameters or shards.
func EmptyParams(raw string) bool {
	raw = strings.TrimSpace(raw)
	return len(raw) >= 2 && raw[0] == '{' && raw[len(raw)-1] == '}' && strings.TrimSpace(raw[1:len(raw)-1]) == ""
}

func ExecuteMaintenance(ctx context.Context, service string, req *pb.ExecuteRequest, kind string, run func(context.Context) (string, error)) (*pb.ExecuteResponse, error) {
	return Execute(ctx, service, req, func(ctx context.Context, r *pb.ExecuteRequest) (string, error) {
		if r.JobType != kind || r.ExecutorCount != 1 || !EmptyParams(r.Params) {
			return "", &rpc.RemoteError{Source: "cronjob", Code: int32(pb.ErrorCode_CRONJOB_INVALID_ARGUMENT), Message: "维护任务类型、参数或执行器数量无效"}
		}
		return run(ctx)
	})
}
