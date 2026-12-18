package main

import (
	"context"
	"log/slog"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/model"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
)

// CloseConnection never changes the database route. A delayed notification
// must not disconnect a device that has already returned to this broker.
func (s *Server) CloseConnection(ctx context.Context, req *pb.ConnectionRef) (*pb.DeviceResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != ServiceName {
		return &pb.DeviceResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_FORBIDDEN, "broker caller required"))}, nil
	}
	if req.GetNodeId() == "" || !mqtt.DeviceIDPattern.MatchString(req.GetDeviceId()) || req.GetConnectionId() == "" {
		return &pb.DeviceResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "connection reference required"))}, nil
	}
	if req.NodeId != s.nodeID {
		return &pb.DeviceResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_VERSION_CONFLICT, "wrong MQTT node"))}, nil
	}
	return &pb.DeviceResponse{Status: resultStatus(s.closeLocal(req))}, nil
}

func (s *Server) closeLocal(ref *pb.ConnectionRef) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	w := s.active[ref.DeviceId]
	if w == nil || w.connectionID != ref.ConnectionId {
		return nil
	}
	s.dropLocked(w)
	return nil
}

func connectionRef(d *model.Device) *pb.ConnectionRef {
	return &pb.ConnectionRef{NodeId: d.NodeId, DeviceId: d.DeviceId, ConnectionId: d.ConnectionId}
}

// Call only after commit and outside s.mu. No durable retry queue: a stale
// target is also rejected when a notification checks the current generation.
func (s *Server) closeInvalidated(ref *pb.ConnectionRef) {
	if ref == nil || ref.NodeId == "" || ref.ConnectionId == "" || ref.NodeId == s.nodeID {
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()
	nodes, err := rpc.Discover(ctx, ServiceName)
	if err == nil {
		for _, node := range nodes {
			if node.ID == ref.NodeId {
				_, err = mqtt.NewClient(node.Address).CloseConnection(ctx, ref)
				break
			}
		}
	}
	if err != nil {
		slog.Warn("MQTT peer close failed", "node", ref.NodeId, "error", err)
	}
}
