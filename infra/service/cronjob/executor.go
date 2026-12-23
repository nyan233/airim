package main

import (
	"context"
	"encoding/json"
	"fmt"
	"strings"

	cronjob "github.com/nyan233/airim/infra/service/cronjob/client"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

// Types are deployed with cronjob. The admin selects a type, never an RPC
// address or method. Each type validates the exact parameters kept in history.
type jobType struct {
	spec     *pb.JobType
	validate func(string) error
}

const probe = "cronjob.probe"

func maintenance(kind, service, description string) jobType {
	return jobType{
		spec: &pb.JobType{JobType: kind, Service: service, Description: description, MaxExecutors: 1, ExampleParams: "{}", RetrySafe: true},
		validate: func(params string) error {
			if !cronjob.EmptyParams(params) {
				return invalid("该任务不接受执行参数")
			}
			return nil
		},
	}
}

var catalog = map[string]jobType{
	cronjob.ExpireStreams: maintenance(cronjob.ExpireStreams, "message", "关闭超过 24 小时的未结束消息流"),
	cronjob.ExpireUploads: maintenance(cronjob.ExpireUploads, "storage", "标记过期上传并安排清理"),
	cronjob.RecoverMedia:  maintenance(cronjob.RecoverMedia, "media", "恢复遗漏或中断的上传验证，清理被拒绝的文件"),
	probe: {
		spec: &pb.JobType{JobType: probe, Service: "cronjob", Description: "执行器连通性检查", MaxExecutors: 16, ExampleParams: `{"label":"daily"}`, RetrySafe: true},
		validate: func(raw string) error {
			var input map[string]string
			if jjs.Unmarshal([]byte(raw), &input) != nil || len(input) > 1 || (len(input) == 1 && input["label"] == "") || len(input["label"]) > 128 {
				return invalid("探针参数应为 {} 或包含 label 的对象，标签最长 128 字节")
			}
			return nil
		},
	},
}

func validateParams(kind, raw string) error {
	def, ok := catalog[kind]
	if !ok || len(raw) > 4096 || !strings.HasPrefix(raw, "{") || !json.Valid([]byte(raw)) {
		return invalid("未知任务类型或参数格式错误")
	}
	return def.validate(raw)
}

// ExecuteCronJob is a side-effect-free reference executor. It uses the same
// discovered RPC path, deadlines and attempt records as external executors.
func (s *Server) ExecuteCronJob(ctx context.Context, r *pb.ExecuteRequest) (*pb.ExecuteResponse, error) {
	return cronjob.Execute(ctx, ServiceName, r, func(_ context.Context, req *pb.ExecuteRequest) (string, error) {
		if req.JobType != probe || req.ExecutorCount > catalog[probe].spec.MaxExecutors {
			return "", invalid("执行请求无效")
		}
		if err := validateParams(probe, req.Params); err != nil {
			return "", err
		}
		return fmt.Sprintf("探针执行成功，分片 %d/%d", req.ExecutorIndex+1, req.ExecutorCount), nil
	})
}
