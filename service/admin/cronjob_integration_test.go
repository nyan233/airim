//go:build integration

package admin_test

import (
	"testing"
	"time"

	cron "github.com/nyan233/airim/infra/service/cronjob/client/pb"
	permission "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
)

func checkCronJobs(t *testing.T, admin gateway, root *pb.SessionResponse, reader string) {
	t.Helper()
	const route = "admin/ManageCronJobs"
	call := func(token string, input *cron.Request) *pb.CronJobResponse {
		t.Helper()
		out := new(pb.CronJobResponse)
		ok(t, admin, route, &pb.CronJobRequest{SessionToken: token, Request: input}, out)
		return out
	}
	job := &cron.Job{JobKey: "ci-check", JobType: "cronjob.probe", CronExpr: "*/5 * * * *", ExecutorCount: 2,
		Params: "{}", TimeZone: "Asia/Shanghai", TimeoutSeconds: 15}
	token := root.SessionToken
	if len(call(reader, &cron.Request{Action: "preview", Job: job}).GetResult().GetPreviewMs()) != 5 {
		t.Fatal("expected five preview times")
	}
	for _, action := range []string{"save", "run", "resolve"} {
		denied := &pb.CronJobRequest{SessionToken: reader, Request: &cron.Request{Action: action, Reason: "read only", Job: job}}
		rejected(t, admin, route, denied, new(pb.CronJobResponse), "permission", int32(permission.ErrorCode_PERMISSION_DENIED))
	}
	save := &cron.Request{Action: "save", Job: job, Reason: "integration"}
	created := call(token, save)
	if !created.CanRun || !created.CanWrite || created.GetResult().GetJob().GetVersion() != 1 {
		t.Fatal("missing root capabilities")
	}
	rejected(t, admin, route, &pb.CronJobRequest{SessionToken: token, Request: save}, new(pb.CronJobResponse),
		"cronjob", int32(cron.ErrorCode_CRONJOB_VERSION_CONFLICT))
	once := &cron.Request{Action: "run", JobKey: job.JobKey, ExpectedVersion: 1, OperationId: "ci-once", Reason: "manual", ActorId: -1}
	run := call(token, once).Result.Run
	if run.GetActorId() != root.Account.Id || run.GetRunId() == "" || run.RunId != call(token, once).Result.GetRun().GetRunId() {
		t.Fatal("actor or duplicate submission")
	}
	deadline := time.Now().Add(30 * time.Second)
	for {
		detail := call(reader, &cron.Request{Action: "detail", RunId: run.RunId})
		r := detail.Result.Run
		if detail.CanRun || detail.CanWrite {
			t.Fatal("unexpected reader permissions")
		}
		if r.State == "SUCCEEDED" && r.Succeeded == 2 && len(r.Attempts) == 2 {
			break
		}
		if time.Now().After(deadline) {
			t.Fatalf("probe did not finish: %v", r)
		}
		time.Sleep(300 * time.Millisecond)
	}
	job.Archived = true
	save.ExpectedVersion = 1
	call(token, save)
}
