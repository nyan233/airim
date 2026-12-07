package main

import (
	"context"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

func (s *Server) CreateTopic(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "CreateTopic")
}
func (s *Server) GetTopic(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "GetTopic")
}
func (s *Server) ListTopics(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ListTopics")
}
func (s *Server) UpdateTopic(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "UpdateTopic")
}
func (s *Server) DeleteTopic(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "DeleteTopic")
}
func (s *Server) CreateSubscription(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "CreateSubscription")
}
func (s *Server) GetSubscription(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "GetSubscription")
}
func (s *Server) ListSubscriptions(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ListSubscriptions")
}
func (s *Server) UpdateSubscription(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "UpdateSubscription")
}
func (s *Server) DeleteSubscription(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "DeleteSubscription")
}
func (s *Server) GetTopicStats(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "GetTopicStats")
}
func (s *Server) ListPartitions(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ListPartitions")
}
func (s *Server) GetSubscriptionStats(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "GetSubscriptionStats")
}
func (s *Server) ListDeliveries(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ListDeliveries")
}
func (s *Server) GetDelivery(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "GetDelivery")
}
func (s *Server) GetMessage(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "GetMessage")
}
func (s *Server) ListMessages(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ListMessages")
}
func (s *Server) PausePublish(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "PausePublish")
}
func (s *Server) ResumePublish(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ResumePublish")
}
func (s *Server) PauseDelivery(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "PauseDelivery")
}
func (s *Server) ResumeDelivery(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ResumeDelivery")
}
func (s *Server) RetryDelivery(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "RetryDelivery")
}
func (s *Server) CreateReplay(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "CreateReplay")
}
func (s *Server) GetOperation(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "GetOperation")
}
func (s *Server) ListOperations(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ListOperations")
}
func (s *Server) ListAdminOperations(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ListAdminOperations")
}
func (s *Server) ListNodes(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "ListNodes")
}
func (s *Server) GetNodeStatus(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "GetNodeStatus")
}
func (s *Server) DrainNode(ctx context.Context, req *pb.AdminRequest) (*pb.AdminResponse, error) {
	return s.admin(ctx, req, "DrainNode")
}
