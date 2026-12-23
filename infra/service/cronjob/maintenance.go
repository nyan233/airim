package main

import (
	"context"
	"errors"

	"github.com/nyan233/airim/infra/rpc"
	cronjob "github.com/nyan233/airim/infra/service/cronjob/client"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
)

// ExpectedVersion zero is create-only, including on concurrent first starts.
// A disabled, edited or archived job remains owned by the administrator.
func (s *Server) ensureMaintenance(ctx context.Context) error {
	for _, job := range []*pb.Job{
		{JobKey: cronjob.ExpireStreams, JobType: cronjob.ExpireStreams, CronExpr: "0 0 * * *", TimeZone: "UTC", ExecutorCount: 1, TimeoutSeconds: 3600, Enabled: true},
		{JobKey: cronjob.ExpireUploads, JobType: cronjob.ExpireUploads, CronExpr: "0 */6 * * *", TimeZone: "UTC", ExecutorCount: 1, TimeoutSeconds: 3600, Enabled: true},
		{JobKey: cronjob.RecoverMedia, JobType: cronjob.RecoverMedia, CronExpr: "*/5 * * * *", TimeZone: "UTC", ExecutorCount: 1, TimeoutSeconds: 3600, Enabled: true},
	} {
		_, err := s.save(ctx, &pb.Request{Job: job})
		var remote *rpc.RemoteError
		if errors.As(err, &remote) && remote.Source == ServiceName && remote.Code == int32(pb.ErrorCode_CRONJOB_VERSION_CONFLICT) {
			continue
		}
		if err != nil {
			return err
		}
	}
	return nil
}
