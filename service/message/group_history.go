package message

import (
	"context"
	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
)

// A group join takes its boundary from the committed stream, even when the
// prospective member is not yet authorized to read any messages.
func (s *Server) GetGroupJoinBoundary(ctx context.Context, req *pb.GroupBoundaryRequest) (*pb.BoundaryResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "group" || req.GetGroupId() == "" {
		return nil, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "group service required")
	}
	row, err := db.First[model.GroupStream](ctx, s.db, eq("group_id", req.GroupId))
	if err != nil {
		return nil, err
	}
	out := &pb.BoundaryResponse{}
	if row != nil {
		out.LatestMsgId = row.LatestMsgId
	}
	return out, nil
}
