package media

import (
	"context"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/media/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

// The bot service has already authenticated the program. Do not treat bot
// tokens as user sessions, or expose grant-by-ID on ordinary media routes.
func (s *Server) UploadAsBot(ctx context.Context, r *pb.BotUploadRequest) (*pb.UploadResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "bot" || r.GetBotUserId() <= 0 {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "bot service required")
	}
	u, err := s.users.GetProfile(ctx, &userpb.GetProfileRequest{UserId: r.BotUserId})
	if err != nil {
		return nil, err
	}
	if !u.GetProfile().GetIsBot() {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "bot identity required")
	}
	switch {
	case r.Begin != nil && r.Chunk == nil && r.Complete == nil && r.Begin.Mode == pb.Mode_MODE_SERVER_ENCRYPTED:
		return s.beginUpload(ctx, r.BotUserId, r.Begin)
	case r.Chunk != nil && r.Begin == nil && r.Complete == nil:
		return s.uploadChunk(ctx, r.BotUserId, r.Chunk)
	case r.Complete != nil && r.Begin == nil && r.Chunk == nil:
		return s.completeUpload(ctx, r.BotUserId, r.Complete)
	default:
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid bot upload")
	}
}
