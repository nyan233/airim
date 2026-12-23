package media

import (
	"context"

	cronjob "github.com/nyan233/airim/infra/service/cronjob/client"
	"github.com/nyan233/airim/infra/service/cronjob/client/pb"
)

func (s *Server) ExecuteCronJob(ctx context.Context, req *pb.ExecuteRequest) (*pb.ExecuteResponse, error) {
	return cronjob.ExecuteMaintenance(ctx, ServiceName, req, cronjob.RecoverMedia, s.recover)
}
