package group

import (
	"context"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/group/client/model"
	"github.com/nyan233/airim/service/group/client/pb"
	user "github.com/nyan233/airim/service/user/client/pb"
)

func (s *Server) profiles(ctx context.Context, ids []int64) map[int64]*user.Profile {
	result := map[int64]*user.Profile{}
	if len(ids) == 0 {
		return result
	}
	call, cancel := context.WithTimeout(ctx, 250*time.Millisecond)
	defer cancel()
	page, err := s.users.BatchGetPublicProfiles(call, &user.BatchProfilesRequest{UserIds: ids})
	if err == nil {
		for _, p := range page.Profiles {
			result[p.Id] = p
		}
	}
	return result
}

// Missing public profiles must not hide an otherwise readable member.
func (s *Server) enrich(ctx context.Context, res *pb.MembersResponse) {
	ids := make([]int64, 0, len(res.Members))
	for _, m := range res.Members {
		ids = append(ids, m.UserId)
	}
	profiles := s.profiles(ctx, ids)
	for _, m := range res.Members {
		p := profiles[m.UserId]
		m.Name = p.GetName()
		m.AvatarUrl = p.GetAvatarUrl()
		m.IsBot = m.IsBot || p.GetIsBot()
		if m.Card == "" {
			m.Card = initialCard(m.Name, m.UserId)
		}
	}
}

// Backfill in small batches. A concurrent card edit always wins.
func (s *Server) BackfillCards(ctx context.Context) {
	size := uint32(100)
	for ctx.Err() == nil {
		var rows []model.Member
		if err := s.db.Select(ctx, &rows, db.Query{Where: []db.Where{eq("card", "")}, Limit: &size}); err != nil || len(rows) == 0 {
			return
		}
		ids := make([]int64, 0, len(rows))
		for _, m := range rows {
			ids = append(ids, m.UserId)
		}
		profiles := s.profiles(ctx, ids)
		for _, m := range rows {
			p := profiles[m.UserId]
			if p == nil {
				continue
			}
			name := initialCard(p.Name, m.UserId)
			if _, err := s.db.Update(ctx, &m, db.Set{"card": name, "search_name": strings.ToLower(name), "is_bot": p.IsBot}, eq("record_key", m.Key), eq("card", "")); err != nil {
				return
			}
		}
		if len(profiles) == 0 {
			select {
			case <-ctx.Done():
				return
			case <-time.After(10 * time.Second):
			}
		}
	}
}

func (s *Server) SearchMembers(ctx context.Context, r *pb.SearchMembersRequest) (*pb.MembersResponse, error) {
	uid, err := authenticate(ctx, s, r.GetSessionToken())
	if err != nil {
		return nil, err
	}
	limit := r.GetLimit()
	if limit == 0 {
		limit = 20
	}
	q := strings.ToLower(strings.TrimSpace(r.GetQuery()))
	if limit > 100 || r.GetAfterUserId() < 0 || !utf8.ValidString(q) || len(q) > 128 || r.Role != nil && (*r.Role < pb.Role_ROLE_MEMBER || *r.Role > pb.Role_ROLE_OWNER) {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid member search")
	}
	where := []db.Where{eq("group_id", r.GroupId), {Column: "user_id", Comparison: db.Greater, Value: r.AfterUserId}}
	if r.Role != nil {
		where = append(where, eq("role", int64(*r.Role)))
	}
	if r.Muted != nil {
		where = append(where, eq("muted", *r.Muted))
	}
	if id, err := strconv.ParseInt(q, 10, 64); err == nil && id > 0 {
		where = append(where, eq("user_id", id))
	} else if q != "" {
		where = append(where, db.Where{Column: "search_name", Comparison: db.GreaterOrEqual, Value: q}, db.Where{Column: "search_name", Comparison: db.LessOrEqual, Value: q + string(utf8.MaxRune)})
	}
	res := &pb.MembersResponse{}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		if _, err := requireMember(ctx, tx, r.GroupId, uid); err != nil {
			return err
		}
		var rows []model.Member
		n := limit + 1
		if err := tx.Select(ctx, &rows, db.Query{Where: where, Order: []db.Order{{Column: "user_id"}}, Limit: &n}); err != nil {
			return err
		}
		if len(rows) > int(limit) {
			rows = rows[:limit]
			res.NextUserId = rows[limit-1].UserId
		}
		for i := range rows {
			res.Members = append(res.Members, memberView(&rows[i]))
		}
		return nil
	})
	if err == nil {
		s.enrich(ctx, res)
	}
	return res, err
}
func (s *Server) LookupMembers(ctx context.Context, r *pb.LookupRequest) (*pb.MembersResponse, error) {
	uid, err := authenticate(ctx, s, r.GetSessionToken())
	if err != nil {
		return nil, err
	}
	res, err := s.lookup(ctx, r.GetGroupId(), uid, r.GetUserIds(), false)
	if err == nil && len(res.Members) > 0 {
		s.enrich(ctx, res)
	}
	return res, err
}
func (s *Server) ResolveMentions(ctx context.Context, r *pb.MentionRequest) (*pb.MembersResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "message" {
		return nil, denied()
	}
	if len(r.GetUserIds()) > 16 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "too many mentions")
	}
	return s.lookup(ctx, r.GetGroupId(), r.GetSenderId(), r.GetUserIds(), true)
}
func (s *Server) lookup(ctx context.Context, id string, uid int64, ids []int64, send bool) (*pb.MembersResponse, error) {
	if len(ids) == 0 || len(ids) > 100 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid member list")
	}
	res := &pb.MembersResponse{}
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		m, err := requireMember(ctx, tx, id, uid)
		if err != nil {
			return err
		}
		if send {
			g, err := db.First[model.Group](ctx, tx, eq("id", id))
			if err != nil {
				return err
			}
			if g == nil || !canSpeak(g, m) {
				return denied()
			}
			res.Revision = g.Revision
		}
		var rows []model.Member
		if err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("group_id", id), db.In("user_id", ids)}}); err != nil {
			return err
		}
		if send && len(rows) != len(ids) {
			return reject(pb.ErrorCode_GROUP_MENTION_TARGET_INVALID, "mentioned member has left")
		}
		for i := range rows {
			res.Members = append(res.Members, memberView(&rows[i]))
		}
		return nil
	})
	return res, err
}
