package group

import (
	"context"
	"crypto/sha256"
	"fmt"
	"strings"
	"unicode"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/group/client/model"
	"github.com/nyan233/airim/service/group/client/pb"
	media "github.com/nyan233/airim/service/media/client/pb"
	message "github.com/nyan233/airim/service/message/client/pb"
	user "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

type changeRequest interface {
	proto.Message
	GetGroupId() string
	GetSessionToken() string
	GetRequestId() string
}

func conflict() error {
	return reject(pb.ErrorCode_GROUP_VERSION_CONFLICT, "group or member has changed")
}
func denied() error { return reject(pb.ErrorCode_GROUP_FORBIDDEN, "group operation is not allowed") }

// Serialize mutations on the group's revision. Replays are recognized before
// comparing versions so a lost reply can never reapply an old removal.
func (s *Server) change(ctx context.Context, action string, req changeRequest, out proto.Message, apply func(*db.Tx, *model.Group, *model.Member) error) error {
	actor, err := authenticate(ctx, s, req.GetSessionToken())
	if err != nil {
		return err
	}
	id, rid := req.GetGroupId(), req.GetRequestId()
	if !groupID.MatchString(id) || rid != "" && !requestID.MatchString(rid) {
		return reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group or request id")
	}
	var receipt *model.Action
	if rid != "" {
		copy := proto.Clone(req).ProtoReflect()
		copy.Clear(copy.Descriptor().Fields().ByName("session_token"))
		data, err := proto.MarshalOptions{Deterministic: true}.Marshal(copy.Interface())
		if err != nil {
			return err
		}
		receipt = &model.Action{Key: memberKey(id, actor) + ":" + rid, Fingerprint: fmt.Sprintf("%s:%x", action, sha256.Sum256(data))}
	}
	var revision int64
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		revision = 0
		proto.Reset(out)
		me, err := member(ctx, tx, id, actor)
		if err != nil {
			return err
		}
		if receipt != nil {
			prev, err := db.First[model.Action](ctx, tx, eq("record_key", receipt.Key))
			if err != nil {
				return err
			}
			if prev != nil {
				if prev.Fingerprint != receipt.Fingerprint {
					return reject(pb.ErrorCode_GROUP_REQUEST_CONFLICT, "request id reused")
				}
				if me == nil && action != "remove" {
					return denied()
				}
				return proto.Unmarshal(prev.Result, out)
			}
		}
		if me == nil {
			if r, ok := req.(*pb.MemberRequest); ok && action == "remove" && r.UserId == actor {
				return nil
			}
			return denied()
		}
		g, err := db.First[model.Group](ctx, tx, eq("id", id))
		if err != nil {
			return err
		}
		if g == nil {
			return reject(pb.ErrorCode_GROUP_NOT_FOUND, "group not found")
		}
		g.Revision++
		if err := apply(tx, g, me); err != nil {
			return err
		}
		revision = g.Revision
		if _, err = tx.Update(ctx, g, db.Set{"revision": g.Revision}, eq("id", id)); err != nil {
			return err
		}
		if receipt == nil {
			return nil
		}
		receipt.Result, err = proto.Marshal(out)
		if err != nil {
			return err
		}
		_, err = tx.Insert(ctx, receipt)
		return err
	})
	if err == nil {
		s.scheduleRefresh()
		if revision > 0 && action == "update" {
			select {
			case s.profileChanges <- &pb.Group{GroupId: id, Revision: revision}:
			default:
			}
		}
	}
	return err
}
func (s *Server) Update(ctx context.Context, req *pb.UpdateRequest) (*pb.GroupResponse, error) {
	out := &pb.GroupResponse{}
	if req.GetAvatarFileId() != "" {
		profile, err := s.Get(ctx, &pb.GroupRequest{SessionToken: req.SessionToken, GroupId: req.GroupId})
		if err != nil {
			return nil, err
		}
		if profile.Group.Self.Role < pb.Role_ROLE_ADMIN {
			return nil, denied()
		}
		a, err := s.media.CheckAttachment(ctx, &media.CheckAttachmentRequest{ResourceId: req.GetAvatarFileId(), UserId: profile.Group.Self.UserId, AvatarGroupId: req.GroupId})
		if err != nil {
			return nil, err
		}
		if !a.GetAsset().GetReady() || a.Asset.Purpose != "group_avatar" {
			return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "avatar is not ready")
		}
	}
	err := s.change(ctx, "update", req, out, func(tx *db.Tx, g *model.Group, me *model.Member) error {
		if me.Role < admin {
			return denied()
		}
		if req.ExpectedVersion != nil && *req.ExpectedVersion != g.ProfileVersion {
			return conflict()
		}
		if req.Name != nil {
			g.Name = strings.TrimSpace(*req.Name)
		}
		if req.Description != nil {
			g.Description = strings.TrimSpace(*req.Description)
		}
		if !validProfile(g.Name, g.Description) {
			return reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group profile")
		}
		if req.Muted != nil {
			g.Muted = *req.Muted
		}
		if req.NewMemberHistoryLimit != nil {
			g.HistoryLimit = int64(*req.NewMemberHistoryLimit)
		}
		if req.AvatarFileId != nil {
			g.AvatarFileId = *req.AvatarFileId
		}
		g.ProfileVersion = g.Revision
		_, err := tx.Update(ctx, g, db.Set{"profile_version": g.ProfileVersion, "muted": g.Muted, "name": g.Name, "description": g.Description, "history_limit": g.HistoryLimit, "avatar_file_id": g.AvatarFileId}, eq("id", g.Id))
		if err != nil {
			return err
		}
		out.Group = view(g, me)
		return subscriptionChanged(ctx, tx, me.UserId, false, true)
	})
	return out, err
}

func initialCard(name string, uid int64) string {
	name = strings.TrimSpace(strings.Map(func(r rune) rune {
		if unicode.IsControl(r) {
			return -1
		}
		return r
	}, name))
	if name == "" {
		return fmt.Sprintf("成员%d", uid)
	}
	r := []rune(name)
	return string(r[:min(32, len(r))])
}
func newMember(g *model.Group, uid int64, profile *user.Profile, head int64) *model.Member {
	card := initialCard(profile.GetName(), uid)
	return &model.Member{Key: memberKey(g.Id, uid), GroupId: g.Id, UserId: uid, Role: int64(pb.Role_ROLE_MEMBER), Card: card, SearchName: strings.ToLower(card), IsBot: profile.GetIsBot(), Version: g.Revision, JoinedRevision: g.Revision, JoinedAfterMsgId: head, FirstVisibleMsgId: max(1, head-g.HistoryLimit+1)}
}

func (s *Server) AddMember(ctx context.Context, req *pb.MemberRequest) (*pb.MemberResponse, error) {
	if req.GetUserId() <= 0 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid user id")
	}
	g, err := s.Get(ctx, &pb.GroupRequest{SessionToken: req.SessionToken, GroupId: req.GroupId})
	if err != nil {
		return nil, err
	}
	if g.Group.Self.Role < pb.Role_ROLE_ADMIN {
		return nil, denied()
	}
	profile, err := s.users.GetProfile(ctx, &user.GetProfileRequest{UserId: req.UserId})
	if err != nil {
		return nil, err
	}
	if profile.GetProfile() == nil || profile.Profile.IsBot && rpc.HeadersFromContext(ctx).FromService != "bot" {
		return nil, denied()
	}
	boundary, err := s.messages.GetGroupJoinBoundary(ctx, &message.GroupBoundaryRequest{GroupId: req.GroupId})
	if err != nil {
		return nil, err
	}
	out := &pb.MemberResponse{}
	err = s.change(ctx, "add", req, out, func(tx *db.Tx, g *model.Group, me *model.Member) error {
		if me.Role < admin {
			return denied()
		}
		row, err := member(ctx, tx, g.Id, req.UserId)
		if err != nil {
			return err
		}
		if row != nil {
			out.Member = memberView(row)
			return nil
		}
		if req.ExpectedHistoryLimit != nil && int64(*req.ExpectedHistoryLimit) != g.HistoryLimit {
			return conflict()
		}
		row = newMember(g, req.UserId, profile.Profile, boundary.LatestMsgId)
		row.Subscribed, err = s.changeCount(ctx, tx, g.Id, 1)
		if err != nil {
			return err
		}
		if _, err = tx.Insert(ctx, row); err != nil {
			return err
		}
		out.Member = memberView(row)
		return subscriptionChanged(ctx, tx, row.UserId, row.Subscribed, true)
	})
	return out, err
}
func (s *Server) RemoveMember(ctx context.Context, req *pb.MemberRequest) (*pb.MemberResponse, error) {
	if req.GetUserId() <= 0 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid user id")
	}
	out := &pb.MemberResponse{}
	err := s.change(ctx, "remove", req, out, func(tx *db.Tx, g *model.Group, me *model.Member) error {
		m, err := member(ctx, tx, g.Id, req.UserId)
		if err != nil || m == nil {
			return err
		}
		if m.Role == owner || me.UserId != m.UserId && (me.Role < admin || me.Role <= m.Role) || m.IsBot && rpc.HeadersFromContext(ctx).FromService != "bot" {
			return denied()
		}
		if req.ExpectedVersion != nil && *req.ExpectedVersion != m.Version {
			return conflict()
		}
		if _, err = s.changeCount(ctx, tx, g.Id, -1); err != nil {
			return err
		}
		if _, err = tx.Delete(ctx, m, eq("record_key", m.Key)); err != nil {
			return err
		}
		return subscriptionChanged(ctx, tx, m.UserId, m.Subscribed, true)
	})
	return out, err
}
func (s *Server) SetMember(ctx context.Context, req *pb.SetMemberRequest) (*pb.MemberResponse, error) {
	if req.GetUserId() <= 0 || req.Role != nil && *req.Role != pb.Role_ROLE_MEMBER && *req.Role != pb.Role_ROLE_ADMIN {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid user or role")
	}
	out := &pb.MemberResponse{}
	err := s.change(ctx, "set", req, out, func(tx *db.Tx, g *model.Group, me *model.Member) error {
		if me.Role < admin || req.Role != nil && me.Role != owner {
			return denied()
		}
		m, err := member(ctx, tx, g.Id, req.UserId)
		if err != nil {
			return err
		}
		if m == nil {
			return reject(pb.ErrorCode_GROUP_NOT_FOUND, "group member not found")
		}
		if me.Role <= m.Role || req.Role != nil && (m.IsBot || m.Card == "") {
			return denied()
		}
		if req.ExpectedVersion != nil && *req.ExpectedVersion != m.Version {
			return conflict()
		}
		if req.Role != nil {
			m.Role = int64(*req.Role)
		}
		if req.Muted != nil {
			m.Muted = *req.Muted
		}
		m.Version = g.Revision
		_, err = tx.Update(ctx, m, db.Set{"role": m.Role, "muted": m.Muted, "version": m.Version}, eq("record_key", m.Key))
		if err != nil {
			return err
		}
		out.Member = memberView(m)
		return subscriptionChanged(ctx, tx, m.UserId, false, true)
	})
	return out, err
}
func (s *Server) SetMyCard(ctx context.Context, req *pb.CardRequest) (*pb.MemberResponse, error) {
	card := strings.TrimSpace(req.GetCard())
	if card == "" || !utf8.ValidString(card) || utf8.RuneCountInString(card) > 32 || strings.IndexFunc(card, unicode.IsControl) >= 0 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group card")
	}
	out := &pb.MemberResponse{}
	err := s.change(ctx, "card", req, out, func(tx *db.Tx, g *model.Group, m *model.Member) error {
		if req.ExpectedVersion != nil && *req.ExpectedVersion != m.Version {
			return conflict()
		}
		m.Card = card
		m.Version = g.Revision
		_, err := tx.Update(ctx, m, db.Set{"card": card, "search_name": strings.ToLower(card), "version": m.Version}, eq("record_key", m.Key))
		if err != nil {
			return err
		}
		out.Member = selfView(m)
		return subscriptionChanged(ctx, tx, m.UserId, false, true)
	})
	return out, err
}
