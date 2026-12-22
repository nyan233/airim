package admin

import (
	"context"
	"os"

	"github.com/nyan233/airim/infra/rpc"
	cronjob "github.com/nyan233/airim/infra/service/cronjob/client"
	permission "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
	"google.golang.org/protobuf/proto"
)

const (
	cronRead  = "admin.cronjob.read"
	cronWrite = "admin.cronjob.write"
	cronRun   = "admin.cronjob.run"
)

func cronPermission(action string) string {
	switch action {
	case "list", "preview", "runs", "detail":
		return cronRead
	case "save":
		return cronWrite
	case "run", "resolve":
		return cronRun
	default:
		return ""
	}
}

func (s *Server) ManageCronJobs(ctx context.Context, req *pb.CronJobRequest) (*pb.CronJobResponse, error) {
	actor, err := s.authenticate(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if actor.MustChangePassword {
		return nil, reject(pb.ErrorCode_ADMIN_PASSWORD_CHANGE_REQUIRED, "change the temporary password")
	}
	action := req.GetRequest().GetAction()
	grant := cronPermission(action)
	if grant == "" {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "unknown cronjob operation")
	}
	allowed := map[string]bool{}
	if actor.Account == rootAccount {
		allowed[cronRead], allowed[cronWrite], allowed[cronRun] = true, true, true
	} else {
		result, err := s.permissions.Check(ctx, &permission.CheckRequest{Key: subjectKey(actor.Id), Permissions: []string{cronRead, cronWrite, cronRun}})
		if err != nil {
			return nil, err
		}
		for _, decision := range result.GetDecisions() {
			if decision.GetAllowed() {
				allowed[decision.Permission] = true
			}
		}
	}
	if !allowed[grant] {
		return nil, &rpc.RemoteError{Source: "permission", Code: int32(permission.ErrorCode_PERMISSION_DENIED), Message: "permission denied"}
	}
	input := proto.CloneOf(req.Request)
	input.ActorId = actor.Id
	if grant != cronRead && !validReason(input.Reason) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "请填写操作原因")
	}
	result, err := cronjob.NewClient(os.Getenv("AIRIM_CRONJOB_ADDR")).Manage(ctx, input)
	if err != nil {
		return nil, err
	}
	if grant != cronRead {
		target := result.GetJob().GetJobKey()
		if run := result.GetRun(); run != nil {
			target = run.GetJob().GetJobKey() + "/" + run.RunId
		}
		audit(ctx, actor.Id, "cronjob_"+action, target, input.Reason)
	}
	return &pb.CronJobResponse{Result: result, CanWrite: allowed[cronWrite], CanRun: allowed[cronRun]}, nil
}
