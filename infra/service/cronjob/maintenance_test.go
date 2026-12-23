package main

import (
	"testing"
	"time"

	cron "github.com/nyan233/airim/infra/service/cronjob/client"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
)

func TestMaintenanceDefaults(t *testing.T) {
	s, ctx := testServer(t)
	s.now = func() time.Time { return time.Date(2026, 12, 24, 8, 35, 0, 0, time.UTC) }
	ready := make(chan error, 2)
	for range 2 {
		go func() { ready <- s.ensureMaintenance(ctx) }()
	}
	for range 2 {
		if err := <-ready; err != nil {
			t.Fatal(err)
		}
	}
	for _, tc := range []struct {
		key, expr, service string
		until              time.Duration
	}{
		{cron.ExpireStreams, "0 0 * * *", "message", 15*time.Hour + 25*time.Minute},
		{cron.ExpireUploads, "0 */6 * * *", "storage", 3*time.Hour + 25*time.Minute},
		{cron.RecoverMedia, "*/5 * * * *", "media", 5 * time.Minute},
	} {
		j, err := getJob(ctx, s.db, tc.key)
		if err != nil || !j.Enabled || j.Version != 1 || j.JobType != tc.key || catalog[j.JobType].spec.Service != tc.service || j.ExecutorCount != 1 || j.Params != "{}" || j.CronExpr != tc.expr || j.TimeZone != "UTC" || j.NextRunAtMs != s.now().Add(tc.until).UnixMilli() {
			t.Fatal(j, err)
		}
		j.ExecutorCount = 2
		if _, err = s.save(ctx, &pb.Request{Job: j, ExpectedVersion: 1}); err == nil {
			t.Fatal("multiple executors accepted")
		}
		j.ExecutorCount = 1
		j.Params = `{"unexpected":true}`
		if _, err = s.save(ctx, &pb.Request{Job: j, ExpectedVersion: 1}); err == nil {
			t.Fatal("unexpected parameter accepted")
		}
		j.Params = "{}"
		j.Enabled = false
		j.Archived = tc.service == "storage"
		j.CronExpr = "5 3 * * *"
		if _, err = s.save(ctx, &pb.Request{ActorId: 7, Job: j, ExpectedVersion: 1}); err != nil {
			t.Fatal(err)
		}
	}
	if err := s.ensureMaintenance(ctx); err != nil {
		t.Fatal(err)
	}
	for _, key := range []string{cron.ExpireStreams, cron.ExpireUploads, cron.RecoverMedia} {
		j, err := getJob(ctx, s.db, key)
		if err != nil || j.Enabled || j.Archived != (key == cron.ExpireUploads) || j.CronExpr != "5 3 * * *" || j.Version != 2 || j.UpdatedBy != 7 || j.NextRunAtMs != 0 {
			t.Fatal(j, err)
		}
	}
}
