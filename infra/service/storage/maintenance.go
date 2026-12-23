package main

import (
	"context"

	cronjob "github.com/nyan233/airim/infra/service/cronjob/client"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
)

func (s *Server) ExecuteCronJob(ctx context.Context, req *pb.ExecuteRequest) (*pb.ExecuteResponse, error) {
	return cronjob.ExecuteMaintenance(ctx, ServiceName, req, cronjob.ExpireUploads, func(ctx context.Context) (string, error) {
		err := s.sweep(ctx, true)
		s.stats.job("expire", err)
		return "扫描完成", err
	})
}
