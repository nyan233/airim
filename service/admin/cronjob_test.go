package admin

import (
	"errors"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	cron "github.com/nyan233/airim/infra/service/cronjob/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

func TestCronJobPermissionsAndStatus(t *testing.T) {
	for action, grant := range map[string]string{
		"list": cronRead, "runs": cronRead, "detail": cronRead, "preview": cronRead,
		"save": cronWrite, "run": cronRun, "resolve": cronRun, "delete": "", "": "",
	} {
		if cronPermission(action) != grant {
			t.Errorf("unexpected permission for %q", action)
		}
	}
	var req pb.CronJobRequest
	if err := jjs.Unmarshal([]byte(`{"request":{"action":"save","job":{"cron_expr":"*/5 * * * *","job_key":"probe","executor_count":3,"params":"{}"}}}`), &req); err != nil ||
		req.GetRequest().GetJob().GetExecutorCount() != 3 || req.Request.Job.CronExpr != "*/5 * * * *" {
		t.Fatalf("admin request: %v %v", &req, err)
	}
	original := &rpc.RemoteError{Source: "cronjob", Code: int32(cron.ErrorCode_CRONJOB_VERSION_CONFLICT), Message: "stale"}
	response, err := rpcResult(t.Context(), (*pb.CronJobResponse)(nil), original)
	var remote *rpc.RemoteError
	if err != nil || !errors.As(response.RPCError(), &remote) || *remote != *original {
		t.Fatal("lost cronjob status", err, response)
	}
}
