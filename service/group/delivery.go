package group

import (
	"context"
	"errors"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/group/client/model"
	"github.com/nyan233/airim/service/group/client/pb"
)

const (
	directMode int64 = iota
	warmingMode
	subscribedMode
)

// A promotion is sticky. The count and the roster are modified under the
// same transaction as the new member. An older snapshot cannot undo it.
func (s *Server) promote(ctx context.Context, tx *db.Tx, g *model.Group) error {
	g.DeliveryMode = warmingMode
	if _, err := tx.Update(ctx, g, db.Set{"delivery_mode": warmingMode}, eq("id", g.Id)); err != nil {
		return err
	}
	var members []model.Member
	if err := tx.Select(ctx, &members, db.Query{Columns: []string{"user_id"}, Where: []db.Where{eq("group_id", g.Id)}, Order: []db.Order{{Column: "user_id"}}}); err != nil {
		return err
	}
	if _, err := tx.Update(ctx, &model.Member{}, db.Set{"subscribed": true}, eq("group_id", g.Id)); err != nil {
		return err
	}
	for _, m := range members {
		if err := subscriptionChanged(ctx, tx, m.UserId, true, false); err != nil {
			return err
		}
	}
	return nil
}

// Cover groups created before delivery modes existed and lowered thresholds.
func (s *Server) promoteExisting(ctx context.Context) error {
	var groups []model.Group
	if err := s.db.Select(ctx, &groups, db.Query{Columns: []string{"id"}, Where: []db.Where{eq("delivery_mode", directMode), {Column: "member_count", Comparison: db.Greater, Value: s.directLimit}}}); err != nil {
		return err
	}
	for _, row := range groups {
		if err := s.db.Transact(ctx, false, func(tx *db.Tx) error {
			g, err := db.First[model.Group](ctx, tx, eq("id", row.Id))
			if err != nil || g == nil || g.DeliveryMode != directMode || g.MemberCount <= s.directLimit {
				return err
			}
			return s.promote(ctx, tx, g)
		}); err != nil {
			return err
		}
	}
	return nil
}

// A refresh is acknowledged only for its exact version. Offline devices
// load the latest snapshot after SUBACK. Keep batching throughout warm-up.
func (s *Server) finishPromotions(ctx context.Context) error {
	_, err := s.db.Raw(ctx, `UPDATE groups_info g SET delivery_mode=2
 WHERE g.delivery_mode=1 AND NOT EXISTS (
 SELECT 1 FROM group_members m JOIN group_subscription_state st ON st.user_id=m.user_id
 WHERE m.group_id=g.id AND st.pending AND st.refresh)`)
	return err
}

func (s *Server) ResolvePushTargets(ctx context.Context, req *pb.PushTargetsRequest) (*pb.PushTargetsResponse, error) {
	if len(req.GetGroupIds()) == 0 || len(req.GroupIds) > 100 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "expected 1 to 100 groups")
	}
	for _, id := range req.GroupIds {
		if !groupID.MatchString(id) {
			return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group")
		}
	}
	res := &pb.PushTargetsResponse{Groups: make(map[string]*pb.PushTarget, len(req.GroupIds))}
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		var groups []model.Group
		if err := tx.Select(ctx, &groups, db.Query{Columns: []string{"id", "member_count", "delivery_mode"}, Where: []db.Where{db.In("id", req.GroupIds)}}); err != nil {
			return err
		}
		var direct []string
		for _, g := range groups {
			target := &pb.PushTarget{}
			switch {
			case g.DeliveryMode == subscribedMode:
				target.Subscription = true
			case g.MemberCount > 100:
				target.Paginated = true
			default:
				direct = append(direct, g.Id)
			}
			res.Groups[g.Id] = target
		}
		if len(direct) == 0 {
			return nil
		}
		var members []model.Member
		if err := tx.Select(ctx, &members, db.Query{Columns: []string{"group_id", "user_id", "joined_after_msg_id"}, Where: []db.Where{db.In("group_id", direct)}}); err != nil {
			return err
		}
		for _, m := range members {
			t := res.Groups[m.GroupId]
			t.UserIds = append(t.UserIds, m.UserId)
			if m.JoinedAfterMsgId > 0 {
				if t.JoinedAfter == nil {
					t.JoinedAfter = map[int64]int64{}
				}
				t.JoinedAfter[m.UserId] = m.JoinedAfterMsgId
			}
		}
		for _, g := range groups {
			t := res.Groups[g.Id]
			if !t.Paginated && !t.Subscription && int64(len(t.UserIds)) != g.MemberCount {
				return errors.New("inconsistent group membership count")
			}
		}
		return nil
	})
	// Count the final result once, even when the transaction was retried.
	if err == nil {
		for _, target := range res.Groups {
			switch {
			case target.Subscription:
				s.subscriptionTargets.Add(1)
			case target.Paginated:
				s.pagedTargets.Add(1)
			default:
				s.directTargets.Add(1)
				s.directMembers.Add(uint64(len(target.UserIds)))
			}
		}
	}
	return res, err
}
