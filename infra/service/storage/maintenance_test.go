package main

import (
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	cron "github.com/nyan233/airim/infra/service/cronjob/client"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
)

func TestCronJobUploadExpiry(t *testing.T) {
	s, _, now := testServer(t, memoryRepo{})
	old := apply(t, s, "expire-test", 42)
	*now = now.Add(25 * time.Hour)
	fresh := apply(t, s, "keep-test", 24)
	req := &pb.ExecuteRequest{JobKey: "expire", JobType: cron.ExpireUploads, RunId: "r1", ExecutorCount: 1, Attempt: 1, Params: "{}", DeadlineMs: time.Now().Add(time.Minute).UnixMilli()}
	if _, err := s.ExecuteCronJob(t.Context(), req); err == nil {
		t.Fatal("missing caller accepted")
	}
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "cronjob"})
	req.JobType = cron.ExpireStreams
	if out, err := s.ExecuteCronJob(ctx, req); err != nil || out.RPCError() == nil {
		t.Fatal(out, err)
	}
	req.JobType = cron.ExpireUploads
	for i := range 2 {
		req.Attempt = int32(i + 1)
		out, err := s.ExecuteCronJob(ctx, req)
		if err != nil || out.RPCError() != nil {
			t.Fatal(out, err)
		}
	}
	for id, state := range map[string]string{old.UploadId: "expired", fresh.UploadId: "uploading"} {
		row, err := s.repo.find(ctx, id, "")
		if err != nil || row.State != state {
			t.Fatal(row, err)
		}
	}
}
