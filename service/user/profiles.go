package user

import (
	"context"
	"github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

// Only the directory fields needed by a group roster leave this method.
func (s *Server) BatchGetPublicProfiles(ctx context.Context, req *pb.BatchProfilesRequest) (*pb.BatchProfilesResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "group" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "group service required")
	}
	if len(req.GetUserIds()) == 0 || len(req.UserIds) > 100 {
		return nil, ErrInvalidArgument
	}
	var users []model.User
	if err := s.orm.Select(ctx, &users, database.Query{Columns: []string{"id", "name", "avatar_url", "account"}, Where: []database.Where{database.In("id", req.UserIds)}}); err != nil {
		return nil, err
	}
	out := &pb.BatchProfilesResponse{}
	for _, u := range users {
		out.Profiles = append(out.Profiles, &pb.Profile{Id: u.Id, Name: u.Name, AvatarUrl: u.AvatarUrl, IsBot: isBotAccount(u.Account)})
	}
	return out, nil
}
