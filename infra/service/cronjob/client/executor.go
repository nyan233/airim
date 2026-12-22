package client

import (
	"context"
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
