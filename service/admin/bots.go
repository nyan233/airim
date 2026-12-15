package admin

import (
	"context"
	"os"

	"github.com/nyan233/airim/service/admin/client/pb"
	bot "github.com/nyan233/airim/service/bot/client"
	botpb "github.com/nyan233/airim/service/bot/client/pb"
)

type merchantAction func(*bot.Client, context.Context, *botpb.AdminRequest) (*botpb.AdminResponse, error)

func (s *Server) manageBot(ctx context.Context, req *pb.MerchantRequest, action string, call merchantAction) (*pb.MerchantResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), "admin.bots.write")
	if err != nil {
		return nil, err
	}
	if !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "reason required")
	}
	result, err := call(bot.NewClient(os.Getenv("AIRIM_BOT_ADDR")), ctx, &botpb.AdminRequest{
		Account:    req.Account,
		Password:   req.Password,
		Name:       req.Name,
		MerchantId: req.MerchantId,
		BotId:      req.BotId,
		Disabled:   req.Disabled,
	})
	if err != nil {
		return nil, err
	}
	audit(ctx, actor.Id, action, result.MerchantId, req.Reason)
	return &pb.MerchantResponse{MerchantId: result.MerchantId}, nil
}

func (s *Server) CreateMerchant(ctx context.Context, req *pb.MerchantRequest) (*pb.MerchantResponse, error) {
	return s.manageBot(ctx, req, "CreateMerchant", (*bot.Client).AdminCreateMerchant)
}

func (s *Server) SetMerchantStatus(ctx context.Context, req *pb.MerchantRequest) (*pb.MerchantResponse, error) {
	return s.manageBot(ctx, req, "SetMerchantStatus", (*bot.Client).AdminSetMerchantStatus)
}

func (s *Server) BanBot(ctx context.Context, req *pb.MerchantRequest) (*pb.MerchantResponse, error) {
	return s.manageBot(ctx, req, "BanBot", (*bot.Client).AdminBanBot)
}

func (s *Server) ListBotDeliveries(ctx context.Context, req *pb.MerchantRequest) (*pb.BotDeliveriesResponse, error) {
	if _, err := s.authorize(ctx, req.SessionToken, "admin.bots.read"); err != nil {
		return nil, err
	}
	list, err := bot.NewClient(os.Getenv("AIRIM_BOT_ADDR")).AdminListDeliveries(ctx, &botpb.AdminRequest{BotId: req.BotId})
	if err != nil {
		return nil, err
	}
	return &pb.BotDeliveriesResponse{Deliveries: list.Deliveries}, nil
}

func (s *Server) RetryBotDelivery(ctx context.Context, req *pb.MerchantRequest) (*pb.BotDeliveriesResponse, error) {
	actor, err := s.authorize(ctx, req.SessionToken, "admin.bots.retry")
	if err != nil {
		return nil, err
	}
	if !validReason(req.Reason) || req.EventId == "" {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "reason and event_id required")
	}
	list, err := bot.NewClient(os.Getenv("AIRIM_BOT_ADDR")).AdminRetryDelivery(ctx, &botpb.AdminRequest{BotId: req.BotId, EventId: req.EventId})
	if err != nil {
		return nil, err
	}
	audit(ctx, actor.Id, "RetryBotDelivery", 0, req.BotId+" "+req.EventId+" "+req.Reason)
	return &pb.BotDeliveriesResponse{Deliveries: list.Deliveries}, nil
}
