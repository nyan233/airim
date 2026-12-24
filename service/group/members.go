package group

import (
	"context"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/group/client/model"
	"github.com/nyan233/airim/service/group/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

const admin = int64(pb.Role_ROLE_ADMIN)
const owner = int64(pb.Role_ROLE_OWNER)

func (s *Server) changeMember(ctx context.Context, token, id string, target int64, apply func(*db.Tx, *model.Member, *model.Member) (*pb.Member, error)) (*pb.MemberResponse, error) {
	user, err := authenticate(ctx, s, token)
	if err != nil {
		return nil, err
	}
	if !groupID.MatchString(id) || target <= 0 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group or user")
	}
	res := &pb.MemberResponse{}
	var changed bool
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		row, err := member(ctx, tx, id, target)
		if err != nil {
			return err
		}
		actor, err := member(ctx, tx, id, user)
		if err != nil {
			return err
		}
		if actor == nil && (user != target || row != nil) {
			return reject(pb.ErrorCode_GROUP_FORBIDDEN, "active group membership required")
		}
		res.Member, err = apply(tx, actor, row)
		changed = (row == nil) != (res.Member == nil)
		return err
	})
	if err == nil && changed {
		s.scheduleRefresh()
	}
	return res, err
}

func (s *Server) changeCount(ctx context.Context, tx *db.Tx, id string, delta int64) (bool, error) {
	g, err := db.First[model.Group](ctx, tx, eq("id", id))
	if err != nil {
		return false, err
	}
	if g == nil {
		return false, reject(pb.ErrorCode_GROUP_NOT_FOUND, "group not found")
	}
	if g.MemberCount+delta > maxMembers {
		return false, reject(pb.ErrorCode_GROUP_FULL, "member limit reached")
	}
	g.MemberCount += delta
	if g.DeliveryMode == directMode && g.MemberCount > s.directLimit {
		if err = s.promote(ctx, tx, g); err != nil {
			return false, err
		}
	}
	_, err = tx.Update(ctx, g, db.Set{"member_count": g.MemberCount}, eq("id", id))
	return g.DeliveryMode != directMode, err
}

func (s *Server) AddMember(ctx context.Context, req *pb.MemberRequest) (*pb.MemberResponse, error) {
	if req.GetUserId() <= 0 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid user_id")
	}
	p, err := s.users.GetProfile(ctx, &userpb.GetProfileRequest{UserId: req.UserId})
	if err != nil {
		return nil, err
	}
	if p.GetProfile().GetIsBot() && rpc.HeadersFromContext(ctx).FromService != "bot" {
		return nil, reject(pb.ErrorCode_GROUP_FORBIDDEN, "use bot installation")
	}
	return s.changeMember(ctx, req.GetSessionToken(), req.GetGroupId(), req.GetUserId(), func(tx *db.Tx, actor, row *model.Member) (*pb.Member, error) {
		if actor == nil || actor.Role < admin {
			return nil, reject(pb.ErrorCode_GROUP_FORBIDDEN, "administrator required")
		}
		if row != nil {
			return memberView(row), nil
		}
		subscribed, err := s.changeCount(ctx, tx, req.GroupId, 1)
		if err != nil {
			return nil, err
		}
		row = &model.Member{Subscribed: subscribed, Key: memberKey(req.GroupId, req.UserId), GroupId: req.GroupId, UserId: req.UserId, Role: int64(pb.Role_ROLE_MEMBER)}
		if _, err = tx.Insert(ctx, row); err != nil {
			return nil, err
		}
		return memberView(row), subscriptionChanged(ctx, tx, row.UserId, subscribed, true)
	})
}

func (s *Server) RemoveMember(ctx context.Context, req *pb.MemberRequest) (*pb.MemberResponse, error) {
	return s.changeMember(ctx, req.GetSessionToken(), req.GetGroupId(), req.GetUserId(), func(tx *db.Tx, actor, row *model.Member) (*pb.Member, error) {
		if row == nil {
			return nil, nil
		}
		if row.Role == owner || (actor.UserId != row.UserId && (actor.Role < admin || actor.Role <= row.Role)) {
			return nil, reject(pb.ErrorCode_GROUP_FORBIDDEN, "cannot remove this member")
		}
		if _, err := s.changeCount(ctx, tx, req.GroupId, -1); err != nil {
			return nil, err
		}
		if _, err := tx.Delete(ctx, row, eq("record_key", row.Key)); err != nil {
			return nil, err
		}
		return nil, subscriptionChanged(ctx, tx, row.UserId, row.Subscribed, true)
	})
}

func (s *Server) SetMember(ctx context.Context, req *pb.SetMemberRequest) (*pb.MemberResponse, error) {
	if req != nil && req.Role != nil && *req.Role != pb.Role_ROLE_MEMBER && *req.Role != pb.Role_ROLE_ADMIN {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid role")
	}
	return s.changeMember(ctx, req.GetSessionToken(), req.GetGroupId(), req.GetUserId(), func(tx *db.Tx, actor, row *model.Member) (*pb.Member, error) {
		if actor == nil || actor.Role < admin || (row != nil && actor.Role <= row.Role) || (req.Role != nil && actor.Role != owner) {
			return nil, reject(pb.ErrorCode_GROUP_FORBIDDEN, "cannot manage this member")
		}
		if row == nil {
			return nil, reject(pb.ErrorCode_GROUP_NOT_FOUND, "group member not found")
		}
		set := db.Set{}
		if req.Role != nil {
			row.Role = int64(*req.Role)
			set["role"] = row.Role
		}
		if req.Muted != nil {
			row.Muted = *req.Muted
			set["muted"] = row.Muted
		}
		if len(set) == 0 {
			return memberView(row), nil
		}
		_, err := tx.Update(ctx, row, set, eq("record_key", row.Key))
		return memberView(row), err
	})
}

func listLimit(input uint32) (uint32, error) {
	if input == 0 {
		return 50, nil
	}
	if input > 100 {
		return 0, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "limit must be at most 100")
	}
	return input, nil
}

func roster(ctx context.Context, tx db.Selector, id string, after int64, n uint32) ([]model.Member, int64, error) {
	var rows []model.Member
	size := n + 1
	err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("group_id", id),
		{Column: "user_id", Comparison: db.Greater, Value: after}}, Order: []db.Order{{Column: "user_id"}}, Limit: &size})
	if len(rows) > int(n) {
		return rows[:n], rows[n-1].UserId, err
	}
	return rows, 0, err
}

func (s *Server) ListMembers(ctx context.Context, req *pb.ListMembersRequest) (*pb.MembersResponse, error) {
	user, err := authenticate(ctx, s, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	limit, err := listLimit(req.GetLimit())
	if err != nil {
		return nil, err
	}
	if req.GetAfterUserId() < 0 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid cursor")
	}
	res := &pb.MembersResponse{}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		if _, err := requireMember(ctx, tx, req.GetGroupId(), user); err != nil {
			return err
		}
		rows, next, err := roster(ctx, tx, req.GroupId, req.AfterUserId, limit)
		if err != nil {
			return err
		}
		res.NextUserId = next
		for i := range rows {
			res.Members = append(res.Members, memberView(&rows[i]))
		}
		return nil
	})
	return res, err
}

func (s *Server) ListDeliveryMembers(ctx context.Context, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_GROUP_FORBIDDEN, "internal method")
	}
	if !groupID.MatchString(req.GetGroupId()) || req.GetAfterUserId() < 0 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group or cursor")
	}
	limit, err := listLimit(req.GetLimit())
	if err != nil {
		return nil, err
	}
	rows, next, err := roster(ctx, s.db, req.GroupId, req.AfterUserId, limit)
	if err != nil {
		return nil, err
	}
	res := &pb.DeliveryResponse{NextUserId: next}
	for _, row := range rows {
		res.UserIds = append(res.UserIds, row.UserId)
	}
	return res, nil
}

func (s *Server) ListMyGroups(ctx context.Context, req *pb.ListMyGroupsRequest) (*pb.GroupsResponse, error) {
	user, err := authenticate(ctx, s, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	limit, err := listLimit(req.GetLimit())
	if err != nil {
		return nil, err
	}
	after := req.GetAfterGroupId()
	if after != "" && !groupID.MatchString(after) {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid cursor")
	}
	res := &pb.GroupsResponse{}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		var rows []model.Member
		size := limit + 1
		err := tx.Select(ctx, &rows, db.Query{
			Columns: []string{"group_id"},
			Where:   []db.Where{eq("user_id", user), {Column: "group_id", Comparison: db.Greater, Value: after}},
			Order:   []db.Order{{Column: "group_id"}}, Limit: &size,
		})
		if err != nil || len(rows) == 0 {
			return err
		}
		if len(rows) > int(limit) {
			rows = rows[:limit]
			res.NextGroupId = rows[limit-1].GroupId
		}
		ids := make([]string, len(rows))
		for i, row := range rows {
			ids[i] = row.GroupId
		}
		var groups []*model.Group
		if err := tx.Select(ctx, &groups, db.Query{
			Where: []db.Where{db.In("id", ids)}, Order: []db.Order{{Column: "id"}},
		}); err != nil {
			return err
		}
		if len(groups) != len(ids) {
			return reject(pb.ErrorCode_GROUP_NOT_FOUND, "group not found")
		}
		for _, group := range groups {
			res.Groups = append(res.Groups, view(group))
		}
		return nil
	})
	return res, err
}
