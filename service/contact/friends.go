package contact

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/contact/client/pb"
)

func (s *Server) ListFriends(ctx context.Context, req *pb.FriendsRequest) (*pb.FriendsResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "timeline" {
		return nil, reject(pb.ErrorCode_CONTACT_FORBIDDEN, "internal method")
	}
	if req.GetUserId() <= 0 || req.GetAfterPeerId() < 0 {
		return nil, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "invalid friends query")
	}
	list, err := s.list(ctx, req.UserId, accepted, req.AfterPeerId, 100)
	if err != nil {
		return nil, err
	}
	out := &pb.FriendsResponse{NextPeerId: list.NextPeerId}
	for _, c := range list.Contacts {
		out.Friends = append(out.Friends, &pb.Friend{PeerId: c.PeerId, ApplicationVersion: c.ApplicationVersion})
	}
	return out, nil
}
