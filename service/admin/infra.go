package admin

import (
	"context"
	"regexp"

	"github.com/nyan233/airim/infra/logquery"
	"github.com/nyan233/airim/infra/rpc"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	nameserverpb "github.com/nyan233/airim/infra/service/nameserver/client/pb"
	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
)

func (s *Server) ListServices(ctx context.Context, req *pb.SessionRequest) (*pb.ServicesResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), infraRead); err != nil {
		return nil, err
	}
	out := &pb.ServicesResponse{}
	for _, entry := range s.registry {
		service := &pb.Service{Name: entry.Service}
		for _, port := range entry.Ports {
			service.Ports = append(service.Ports, &pb.ServicePort{Kind: port.Kind, Port: uint32(port.Port)})
		}
		out.Services = append(out.Services, service)
	}
	return out, nil
}

func (s *Server) DiscoverService(ctx context.Context, req *pb.DiscoverServiceRequest) (*pb.NodesResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), infraRead); err != nil {
		return nil, err
	}
	nodes, err := s.discover(ctx, req.GetService())
	return &pb.NodesResponse{Nodes: nodes}, err
}

func (s *Server) discover(ctx context.Context, service string) ([]*nameserverpb.Node, error) {
	for _, entry := range s.registry {
		if entry.Service == service {
			out, err := s.nameserver.Discover(ctx, &nameserverpb.DiscoverRequest{Service: service})
			return out.GetNodes(), err
		}
	}
	return nil, reject(pb.ErrorCode_ADMIN_NOT_FOUND, "service is not in the port registry")
}

func (s *Server) GetNodeMetrics(ctx context.Context, req *pb.NodeMetricsRequest) (*pb.NodeMetricsResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), infraRead); err != nil {
		return nil, err
	}
	nodes, err := s.discover(ctx, req.GetService())
	if err != nil {
		return nil, err
	}
	for _, node := range nodes {
		if node.NodeId == req.GetNodeId() {
			snapshot, err := rpc.FetchMetrics(ctx, node.Address)
			return &pb.NodeMetricsResponse{PrometheusText: string(snapshot)}, err
		}
	}
	return nil, reject(pb.ErrorCode_ADMIN_NOT_FOUND, "registered service node not found")
}

func (s *Server) ListMQTopics(ctx context.Context, req *pb.MQRequest) (*pb.MQResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), infraRead); err != nil {
		return nil, err
	}
	out, err := s.mq.ListTopics(ctx, &mqpb.AdminRequest{PageToken: req.GetCursor(), PageSize: req.GetLimit()})
	return &pb.MQResponse{Result: out}, err
}

func (s *Server) GetMQTopicStats(ctx context.Context, req *pb.MQRequest) (*pb.MQResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), infraRead); err != nil {
		return nil, err
	}
	out, err := s.mq.GetTopicStats(ctx, &mqpb.AdminRequest{Topic: req.GetTopic()})
	return &pb.MQResponse{Result: out}, err
}

func (s *Server) ListMQTTDevices(ctx context.Context, req *pb.MQTTDevicesRequest) (*pb.MQTTDevicesResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), infraRead); err != nil {
		return nil, err
	}
	if req.GetOptions() == nil {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "device list options required")
	}
	out, err := s.mqtt.ListDevices(ctx, req.Options)
	return &pb.MQTTDevicesResponse{Devices: out.GetDevices(), NextAfterDeviceId: out.GetNextAfterDeviceId()}, err
}

func (s *Server) GetMQTTStatus(ctx context.Context, req *pb.SessionRequest) (*pb.MQTTStatusResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), infraRead); err != nil {
		return nil, err
	}
	out, err := s.mqtt.GetNodeStatus(ctx, &mqttpb.NodeStatusRequest{})
	return &pb.MQTTStatusResponse{Node: out}, err
}

func (s *Server) GetPermissionStatus(ctx context.Context, req *pb.SessionRequest) (*pb.PermissionStatusResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), infraRead); err != nil {
		return nil, err
	}
	out, err := s.permissions.GetNodeStatus(ctx, &permissionpb.NodeStatusRequest{})
	return &pb.PermissionStatusResponse{Ready: out.GetReady()}, err
}

var loggedRequestID = regexp.MustCompile("^[A-Za-z0-9._-]{1,128}$")

func (s *Server) QueryRequestLogs(ctx context.Context, req *pb.LogsRequest) (*pb.LogsResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), logsRead); err != nil {
		return nil, err
	}
	if !loggedRequestID.MatchString(req.GetRequestId()) || req.GetLimit() > 100 {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid request ID or log limit")
	}
	if s.logs == nil {
		return nil, reject(pb.ErrorCode_ADMIN_UNAVAILABLE, "request log backend is not configured")
	}
	limit := int(req.GetLimit())
	if limit == 0 {
		limit = 50
	}
	trace, err := s.logs.ByRequest(ctx, req.RequestId, logquery.Options{Limit: limit})
	if err != nil {
		return nil, err
	}
	out := &pb.LogsResponse{Truncated: trace.Truncated}
	size := 0
	for _, entry := range trace.Entries {
		for key, val := range entry {
			size += len(key) + len(val)
		}
		if size > 512<<10 {
			out.Truncated = true
			break
		}
		out.Entries = append(out.Entries, &pb.LogEntry{Fields: entry})
	}
	for _, call := range trace.Calls {
		view := &pb.LogCall{CallId: call.ID, CallFromId: call.ParentID, Service: call.Service, ParentMissing: call.ParentMissing}
		for _, index := range call.EntryIndexes {
			if index < len(out.Entries) {
				view.EntryIndexes = append(view.EntryIndexes, uint32(index))
			}
		}
		if len(view.EntryIndexes) != 0 {
			out.Calls = append(out.Calls, view)
		}
	}
	return out, nil
}
