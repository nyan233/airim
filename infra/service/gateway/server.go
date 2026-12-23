package main

import (
	"context"
	"regexp"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/pb/options"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/gateway/client/pb"
)

var (
	serviceName   = regexp.MustCompile(`^[a-zA-Z_][a-zA-Z0-9_-]{0,63}$`)
	rpcMethodName = regexp.MustCompile(`^[a-zA-Z_][a-zA-Z0-9_]{0,63}$`)
)

type Server struct {
	catalog *catalog
}

func reject(code pb.ErrorCode, message string) error {
	return &rpc.RemoteError{Source: ServiceName, Code: int32(code), Message: message}
}

func rpcResult[T any, P interface {
	*T
	SetStatus(*pb.Status)
}](ctx context.Context, response P, err error) (P, error) {
	if err == nil {
		return response, nil
	}
	remote := rpc.PublicError(ctx, ServiceName, err)
	response = new(T)
	response.SetStatus(&pb.Status{Source: remote.Source, Code: remote.Code, Message: remote.Message})
	return response, nil
}

func requireAdminService(ctx context.Context) error {
	if rpc.HeadersFromContext(ctx).FromService != "admin" {
		return reject(pb.ErrorCode_GATEWAY_PERMISSION_DENIED, "admin service required")
	}
	return nil
}

func (s *Server) RegisterService(ctx context.Context, req *pb.RegisterServiceRequest) (*pb.RegisterServiceResponse, error) {
	metadata := req.GetMetadata()
	name := metadata.GetService()
	caller := rpc.HeadersFromContext(ctx).FromService
	if caller == "" || caller != name {
		return nil, reject(pb.ErrorCode_GATEWAY_PERMISSION_DENIED, "a service may register only its own routes")
	}
	nodeID := req.GetNodeId()
	node, err := validateRegistration(metadata, nodeID)
	if err != nil {
		return nil, err
	}
	_, err = s.catalog.transact(ctx, func(data *catalogData, now time.Time) (bool, error) {
		if data.Nodes[name] == nil {
			data.Nodes[name] = make(map[string]serviceNode)
		}
		node.ExpiresAt = max(data.Nodes[name][nodeID].ExpiresAt, now.Add(nodeLease).UnixMilli())
		data.Nodes[name][nodeID] = node
		data.reconcileRoutes()
		return true, nil
	})
	if err != nil {
		return nil, err
	}
	return &pb.RegisterServiceResponse{}, nil
}

func validateRegistration(metadata *options.ServiceMetadata, id string) (serviceNode, error) {
	kind := metadata.GetKind()
	methods := metadata.GetMethods()
	if !serviceName.MatchString(metadata.GetService()) ||
		(kind != options.ServiceKind_SERVICE_KIND_BIZ && kind != options.ServiceKind_SERVICE_KIND_INFRA) ||
		id == "" || len(id) > 256 || strings.TrimSpace(id) != id ||
		len(methods) == 0 || len(methods) > 512 {
		return serviceNode{}, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "invalid service metadata")
	}
	node := serviceNode{Kind: kind, Methods: make(map[string]methodSpec, len(methods))}
	for _, method := range methods {
		name, visibility := method.GetName(), method.GetVisibility()
		rate := quota{Rate: method.GetRatePerSecond(), Burst: method.GetBurst()}
		if !rpcMethodName.MatchString(name) || node.Methods[name] != (methodSpec{}) || !rate.valid() ||
			(visibility != options.MethodVisibility_METHOD_VISIBILITY_INTERNAL &&
				visibility != options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL) {
			return serviceNode{}, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "invalid method metadata")
		}
		anonymous, cred := method.GetAllowAnonymous(), method.GetCredential()
		if method.GetRawHttp() && (kind != options.ServiceKind_SERVICE_KIND_BIZ || visibility != options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL) {
			return serviceNode{}, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "raw HTTP requires an external business method")
		}
		if anonymous && (kind != options.ServiceKind_SERVICE_KIND_BIZ || visibility != options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL) {
			return serviceNode{}, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "anonymous access requires an external business method")
		}
		if metadata.Service == "bot" && visibility == options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL {
			if anonymous && cred != "anonymous" {
				return serviceNode{}, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "conflicting bot credential domain")
			}
			switch cred {
			case "im", "bot", "merchant", "anonymous":
			default:
				return serviceNode{}, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "missing bot credential domain")
			}
		} else if cred != "" {
			return serviceNode{}, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "unexpected credential domain")
		}
		node.Methods[name] = methodSpec{RawHTTP: method.GetRawHttp(), Default: rate, Visibility: visibility, Credential: cred, AllowAnonymous: anonymous}
	}
	return node, nil
}

func (s *Server) ListRoutes(ctx context.Context, req *pb.ListRoutesRequest) (*pb.ListRoutesResponse, error) {
	if err := requireAdminService(ctx); err != nil {
		return nil, err
	}
	if (req.GetService() != "" && !serviceName.MatchString(req.GetService())) ||
		(req.GetMethod() != "" && !rpcMethodName.MatchString(req.GetMethod())) ||
		(req.GetAfterRoute() != "" && !validRoute(req.GetAfterRoute())) {
		return nil, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "invalid route filter")
	}
	snapshot, err := s.catalog.transact(ctx, nil)
	if err != nil {
		return nil, err
	}
	return snapshot.list(req), nil
}

func (s *Server) GetRateLimit(ctx context.Context, req *pb.RouteRequest) (*pb.RouteResponse, error) {
	if err := requireAdminService(ctx); err != nil {
		return nil, err
	}
	if !validRoute(req.GetRoute()) {
		return nil, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "invalid route")
	}
	snapshot, err := s.catalog.transact(ctx, nil)
	if err != nil {
		return nil, err
	}
	return routeResponse(snapshot, req.GetRoute())
}

func (s *Server) UpdateRateLimit(ctx context.Context, req *pb.UpdateRateLimitRequest) (*pb.RouteResponse, error) {
	if err := requireAdminService(ctx); err != nil {
		return nil, err
	}
	limit := quota{Rate: req.GetLimit().GetRatePerSecond(), Burst: req.GetLimit().GetBurst()}
	if !limit.valid() {
		return nil, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "rate and burst must be between 1 and 1000000")
	}
	return s.setLimit(ctx, req.GetRoute(), req.GetVersion(), limit)
}

func (s *Server) ResetRateLimit(ctx context.Context, req *pb.ResetRateLimitRequest) (*pb.RouteResponse, error) {
	if err := requireAdminService(ctx); err != nil {
		return nil, err
	}
	return s.setLimit(ctx, req.GetRoute(), req.GetVersion(), quota{})
}

func (s *Server) setLimit(ctx context.Context, route string, version uint64, limit quota) (*pb.RouteResponse, error) {
	if !validRoute(route) || version == 0 {
		return nil, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "valid route and version required")
	}
	snapshot, err := s.catalog.transact(ctx, func(data *catalogData, _ time.Time) (bool, error) {
		record := data.Routes[route]
		if !record.Active {
			return false, reject(pb.ErrorCode_GATEWAY_NOT_FOUND, "route not found")
		}
		if !record.public() {
			return false, reject(pb.ErrorCode_GATEWAY_INVALID_ARGUMENT, "rate limits apply only to external business routes")
		}
		if record.Version != version {
			return false, reject(pb.ErrorCode_GATEWAY_CONFLICT, "route changed, reload before saving")
		}
		if record.Override == limit {
			return false, nil
		}
		record.Override = limit
		data.setRoute(route, record)
		return true, nil
	})
	if err != nil {
		return nil, err
	}
	return routeResponse(snapshot, route)
}

func routeResponse(snapshot *catalogSnapshot, route string) (*pb.RouteResponse, error) {
	record := snapshot.Routes[route]
	if !record.Active {
		return nil, reject(pb.ErrorCode_GATEWAY_NOT_FOUND, "route not found")
	}
	return &pb.RouteResponse{Route: record.pb(route)}, nil
}

func validRoute(route string) bool {
	service, method, found := strings.Cut(route, "/")
	return found && serviceName.MatchString(service) && rpcMethodName.MatchString(method)
}
