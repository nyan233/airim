package admin

import (
	"context"
	"fmt"
	"math"

	"github.com/nyan233/airim/infra/config"
	metakvpb "github.com/nyan233/airim/infra/service/metakv/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
)

func (s *Server) configPath(service, name string) (string, error) {
	if service == "call" && name == "relay_policy" {
		return "", reject(pb.ErrorCode_ADMIN_FORBIDDEN, "use the dedicated call relay page")
	}
	if service == "storage" && name == "object_storage" {
		return "", reject(pb.ErrorCode_ADMIN_FORBIDDEN, "use the dedicated storage page")
	}
	for _, item := range s.registry {
		if item.Service == service {
			path, err := config.JSONConfigPath(service, name)
			if err != nil {
				return "", reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid config name")
			}
			return path, nil
		}
	}
	return "", reject(pb.ErrorCode_ADMIN_NOT_FOUND, "service is not in the port registry")
}

func (s *Server) GetServiceConfig(ctx context.Context, req *pb.GetServiceConfigRequest) (*pb.ServiceConfigResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), ""); err != nil {
		return nil, err
	}
	path, err := s.configPath(req.GetService(), req.GetName())
	if err != nil {
		return nil, err
	}
	out, err := s.configs.Get(ctx, &metakvpb.GetRequest{Key: path})
	if err != nil {
		return nil, err
	}
	if out.GetExists() {
		if err := config.ValidateJSON(out.Value); err != nil {
			return nil, err
		}
	}
	return &pb.ServiceConfigResponse{Exists: out.Exists, Version: out.Version, Json: string(out.Value)}, nil
}

func (s *Server) PutServiceConfig(ctx context.Context, req *pb.PutServiceConfigRequest) (*pb.ServiceConfigResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), "")
	if err != nil {
		return nil, err
	}
	if req.ExpectedVersion == nil || req.GetExpectedVersion() == math.MaxUint64 || !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "expected version and reason required")
	}
	path, err := s.configPath(req.GetService(), req.GetName())
	if err != nil {
		return nil, err
	}
	doc := []byte(req.GetJson())
	if err := config.ValidateJSON(doc); err != nil {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid JSON configuration")
	}
	version := req.GetExpectedVersion() + 1
	out, err := s.configs.Put(ctx, &metakvpb.PutRequest{Key: path, Value: doc, Version: &version})
	if err != nil {
		return nil, err
	}
	if out.Conflict {
		return nil, reject(pb.ErrorCode_ADMIN_CONFLICT, fmt.Sprintf("configuration version conflict: current version %d", out.Version))
	}
	audit(ctx, actor.Id, "put_service_config", req.Service+"/"+req.Name, req.Reason)
	return &pb.ServiceConfigResponse{Exists: true, Version: out.Version}, nil
}
