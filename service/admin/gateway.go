package admin

import (
	"context"

	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
)

const (
	gatewayRead  = "admin.gateway.read"
	gatewayWrite = "admin.gateway.write"
)

func (s *Server) ListGatewayRoutes(ctx context.Context, req *pb.ListGatewayRoutesRequest) (*pb.GatewayRoutesResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), gatewayRead); err != nil {
		return nil, err
	}
	out, err := s.gateway.ListRoutes(ctx, &gatewaypb.ListRoutesRequest{
		AfterRoute: req.GetAfterRoute(),
		Limit:      req.GetLimit(),
		Service:    req.GetService(),
		Method:     req.GetMethod(),
	})
	if err != nil {
		return nil, err
	}
	return &pb.GatewayRoutesResponse{Routes: out.GetRoutes(), NextRoute: out.GetNextRoute()}, nil
}

func (s *Server) GetGatewayRateLimit(ctx context.Context, req *pb.GetGatewayRateLimitRequest) (*pb.GatewayRateLimitResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), gatewayRead); err != nil {
		return nil, err
	}
	out, err := s.gateway.GetRateLimit(ctx, &gatewaypb.RouteRequest{Route: req.GetRoute()})
	if err != nil {
		return nil, err
	}
	return &pb.GatewayRateLimitResponse{Route: out.GetRoute()}, nil
}

func (s *Server) UpdateGatewayRateLimit(ctx context.Context, req *pb.UpdateGatewayRateLimitRequest) (*pb.GatewayRateLimitResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), gatewayWrite)
	if err != nil {
		return nil, err
	}
	if req.Version == nil || !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "version and reason required")
	}
	out, err := s.gateway.UpdateRateLimit(ctx, &gatewaypb.UpdateRateLimitRequest{
		Route:   req.GetRoute(),
		Limit:   req.GetLimit(),
		Version: req.GetVersion(),
	})
	if err != nil {
		return nil, err
	}
	audit(ctx, actor.Id, "update_gateway_rate_limit", req.GetRoute(), req.GetReason())
	return &pb.GatewayRateLimitResponse{Route: out.GetRoute()}, nil
}

func (s *Server) ResetGatewayRateLimit(ctx context.Context, req *pb.ResetGatewayRateLimitRequest) (*pb.GatewayRateLimitResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), gatewayWrite)
	if err != nil {
		return nil, err
	}
	if req.Version == nil || !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "version and reason required")
	}
	out, err := s.gateway.ResetRateLimit(ctx, &gatewaypb.ResetRateLimitRequest{Route: req.GetRoute(), Version: req.GetVersion()})
	if err != nil {
		return nil, err
	}
	audit(ctx, actor.Id, "reset_gateway_rate_limit", req.GetRoute(), req.GetReason())
	return &pb.GatewayRateLimitResponse{Route: out.GetRoute()}, nil
}
