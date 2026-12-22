package bot

import (
	"context"
	"errors"
	"fmt"
	"strings"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
)

func denied(err error) bool {
	var r *rpc.RemoteError
	return errors.As(err, &r) && r.Code >= 10000 && r.Code <= 20000
}

func liveBot(ctx context.Context, q db.Selector, id string) (*model.Bot, *model.Merchant, error) {
	b, err := findBot(ctx, q, id)
	if err != nil {
		return nil, nil, err
	}
	if b.Disabled || b.Banned {
		return nil, nil, unavailable()
	}
	m, err := activeMerchant(ctx, q, b.MerchantId)
	return b, m, err
}

func (s *Server) ListMarket(ctx context.Context, r *pb.MarketRequest) (*pb.BotsResponse, error) {
	if _, err := s.identity(ctx, r.SessionToken); err != nil {
		return nil, err
	}
	var rows []model.Bot
	if err := s.db.Select(ctx, &rows, db.Query{Where: []db.Where{eq("listed", true), eq("disabled", false), eq("banned", false)}, Order: []db.Order{{Column: "username"}}}); err != nil {
		return nil, err
	}
	res := &pb.BotsResponse{}
	query := strings.ToLower(strings.TrimSpace(r.Query))
	for j := range rows {
		b := &rows[j]
		if (r.Category != "" && r.Category != b.Category) || !strings.Contains(strings.ToLower(b.Name+" @"+b.Username+" "+b.Description), query) {
			continue
		}
		m, err := activeMerchant(ctx, s.db, b.MerchantId)
		if denied(err) {
			continue
		}
		if err != nil {
			return nil, err
		}
		res.Bots = append(res.Bots, info(b, m))
	}
	return res, nil
}

func (s *Server) GetBot(ctx context.Context, r *pb.ManageRequest) (*pb.BotResponse, error) {
	if _, err := s.identity(ctx, r.SessionToken); err != nil {
		return nil, err
	}
	b, m, err := liveBot(ctx, s.db, r.BotId)
	if err != nil {
		return nil, err
	}
	if !b.Listed {
		return nil, notFound()
	}
	return &pb.BotResponse{Bot: info(b, m)}, nil
}

func scope(group string) string {
	if group != "" {
		return "group"
	}
	return "private"
}

func targetKey(target int64, group string) string {
	if group != "" {
		return "group:" + group
	}
	return fmt.Sprintf("user:%d", target)
}

func invitation(ctx context.Context, q db.Selector, hash, group string) (*model.Invite, error) {
	v, err := db.First[model.Invite](ctx, q, eq("digest", hash))
	if err != nil {
		return nil, err
	}
	if v == nil || v.Disabled || v.ExpiresAtMs <= nowMS() || v.Uses >= v.MaxUses || v.Scope != "" && v.Scope != scope(group) {
		return nil, reject(pb.ErrorCode_BOT_INVITATION_UNAVAILABLE, "invitation unavailable")
	}
	return v, nil
}

func (s *Server) PreviewInvitation(ctx context.Context, r *pb.InstallRequest) (*pb.BotResponse, error) {
	if _, err := s.identity(ctx, r.SessionToken); err != nil {
		return nil, err
	}
	v, err := invitation(ctx, s.db, digest(r.InvitationCode), r.GroupId)
	if err != nil {
		return nil, err
	}
	b, m, err := liveBot(ctx, s.db, v.BotId)
	if err != nil {
		return nil, err
	}
	return &pb.BotResponse{Bot: info(b, m)}, nil
}

func (s *Server) access(ctx context.Context, session, group string, manage bool) (int64, error) {
	u, err := s.identity(ctx, session)
	if err != nil {
		return 0, err
	}
	if group == "" {
		return u, nil
	}
	a, err := s.groups.CheckAccess(ctx, &grouppb.AccessRequest{UserId: u, GroupId: group})
	if err != nil {
		return 0, err
	}
	if !a.CanRead || manage && a.Role < grouppb.Role_ROLE_ADMIN {
		return 0, forbidden()
	}
	return u, nil
}

func permissions(b *model.Bot, r *pb.InstallRequest) error {
	if r.ReceiveMode < pb.ReceiveMode_NONE || r.ReceiveMode > pb.ReceiveMode_ALL {
		return invalid("select NONE, MENTION or ALL")
	}
	if r.ReceiveMode == pb.ReceiveMode_ALL && !b.CanReadAll || r.CanSendMessage && !b.CanSendMessage {
		return forbidden()
	}
	return nil
}

func installed(b *model.Bot, m *model.Merchant, i *model.Installation) *pb.Installation {
	return &pb.Installation{
		InstallationId:   i.Id,
		Bot:              info(b, m),
		PeerId:           b.UserId,
		GroupId:          i.GroupId,
		ConversationType: scope(i.GroupId),
		ReceiveMode:      pb.ReceiveMode(i.Mode),
		CanSendMessage:   i.CanSendMessage,
	}
}

func external(i *model.Installation) *pb.Installation {
	return &pb.Installation{
		InstallationId:   i.Id,
		ConversationId:   i.ConversationId,
		ConversationType: scope(i.GroupId),
		ReceiveMode:      pb.ReceiveMode(i.Mode),
		CanSendMessage:   i.CanSendMessage,
	}
}

func (s *Server) boundary(ctx context.Context, b *model.Bot, i *model.Installation) (int64, error) {
	res, err := s.messages.GetConversationBoundary(ctx, &msg.BotEvent{BotUserId: b.UserId, PeerId: i.TargetId, GroupId: i.GroupId})
	return res.GetLatestMsgId(), err
}

func (s *Server) link(ctx context.Context, session string, b *model.Bot, i *model.Installation, add bool) error {
	if i.GroupId == "" {
		r := &contactpb.PeerRequest{SessionToken: session, PeerId: b.UserId}
		if add {
			_, err := s.contacts.InstallBot(ctx, r)
			return err
		}
		_, err := s.contacts.Remove(ctx, r)
		return err
	}
	r := &grouppb.MemberRequest{SessionToken: session, GroupId: i.GroupId, UserId: b.UserId}
	if add {
		_, err := s.groups.AddMember(ctx, r)
		return err
	}
	_, err := s.groups.RemoveMember(ctx, r)
	return err
}

// Reserve a slot and invitation together. A retry can resume a pending
// installation after an interrupted contact/group RPC. Pending rows grant no access.
func (s *Server) InstallBot(ctx context.Context, r *pb.InstallRequest) (*pb.InstallationResponse, error) {
	actor, err := s.access(ctx, r.SessionToken, r.GroupId, true)
	if err != nil {
		return nil, err
	}
	if r.RequestId == "" || len(r.RequestId) > 128 {
		return nil, invalid("request_id required")
	}
	target := actor
	if r.GroupId != "" {
		target = 0
	}
	key := targetKey(target, r.GroupId)
	var i *model.Installation
	var b *model.Bot
	var m *model.Merchant
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		id := r.BotId
		hash := ""
		if r.InvitationCode != "" {
			hash = digest(r.InvitationCode)
			v, err := db.First[model.Invite](ctx, tx, eq("digest", hash))
			if err != nil {
				return err
			}
			if v == nil || id != "" && id != v.BotId {
				return reject(pb.ErrorCode_BOT_INVITATION_UNAVAILABLE, "invalid invitation")
			}
			id = v.BotId
		}
		var e error
		b, m, e = liveBot(ctx, tx, id)
		if e != nil {
			return e
		}
		if !b.Listed && hash == "" {
			return notFound()
		}
		if e = permissions(b, r); e != nil {
			return e
		}
		k := id + ":" + key
		fp := digest(fmt.Sprintf("%d/%d/%t/%s", actor, r.ReceiveMode, r.CanSendMessage, hash))
		i, e = db.First[model.Installation](ctx, tx, eq("record_key", k))
		if e != nil {
			return e
		}
		if i != nil {
			if i.RequestId != r.RequestId || i.Fingerprint != fp || (!i.Active && i.Epoch != 0) {
				return conflict()
			}
			return nil
		}
		if hash != "" {
			v, e := invitation(ctx, tx, hash, r.GroupId)
			if e != nil {
				return e
			}
			if _, e = tx.Update(ctx, v, db.Set{"uses": v.Uses + 1}, eq("digest", hash)); e != nil {
				return e
			}
		}
		i = &model.Installation{
			RecordKey:      k,
			Id:             random("ins_"),
			BotId:          id,
			TargetId:       target,
			GroupId:        r.GroupId,
			ConversationId: s.scoped("oc_", b.MerchantId, key),
			Mode:           int64(r.ReceiveMode),
			CanSendMessage: r.CanSendMessage,
			RequestId:      r.RequestId,
			Fingerprint:    fp,
			InviteDigest:   hash,
			CreatedAtMs:    nowMS(),
		}
		_, e = tx.Insert(ctx, i)
		return e
	})
	if err != nil {
		return nil, err
	}
	if !i.Active {
		if err = s.link(ctx, r.SessionToken, b, i, true); err != nil {
			if denied(err) {
				if e := s.release(ctx, i); e != nil {
					return nil, e
				}
			}
			return nil, err
		}
		i.Boundary, err = s.boundary(ctx, b, i)
		if err != nil {
			return nil, err
		}
		i.Epoch = 1
		i.Active = true
		err = s.deliveryTx(ctx, func(tx *db.Tx) error {
			res, e := tx.Update(ctx, i, db.Set{"active": true, "boundary": i.Boundary, "epoch": i.Epoch}, eq("id", i.Id), eq("epoch", int64(0)))
			if e != nil {
				return e
			}
			if res.RowsAffected != 1 {
				return conflict()
			}
			return s.lifecycle(ctx, tx, b, m, i, "installation.created")
		})
		if err != nil {
			return nil, err
		}
	}
	return &pb.InstallationResponse{Installation: installed(b, m, i)}, nil
}

func (s *Server) release(ctx context.Context, i *model.Installation) error {
	return s.db.Transact(ctx, false, func(tx *db.Tx) error {
		res, err := tx.Delete(ctx, i, eq("id", i.Id), eq("epoch", int64(0)))
		if err != nil || res.RowsAffected == 0 || i.InviteDigest == "" {
			return err
		}
		v, err := db.First[model.Invite](ctx, tx, eq("digest", i.InviteDigest))
		if err != nil || v == nil || v.Uses <= 0 {
			return err
		}
		_, err = tx.Update(ctx, v, db.Set{"uses": v.Uses - 1}, eq("digest", v.Digest))
		return err
	})
}

func (s *Server) authorize(ctx context.Context, session, id string, manage bool) (*model.Installation, int64, error) {
	i, err := db.First[model.Installation](ctx, s.db, eq("id", id))
	if err != nil {
		return nil, 0, err
	}
	if i == nil || i.Epoch == 0 || !manage && !i.Active {
		return nil, 0, notFound()
	}
	u, err := s.access(ctx, session, i.GroupId, manage)
	if err != nil {
		return nil, 0, err
	}
	if i.GroupId == "" && i.TargetId != u {
		return nil, 0, forbidden()
	}
	return i, u, nil
}

func (s *Server) UpdatePermissions(ctx context.Context, r *pb.InstallRequest) (*pb.InstallationResponse, error) {
	i, _, err := s.authorize(ctx, r.SessionToken, r.InstallationId, true)
	if err != nil {
		return nil, err
	}
	if !i.Active {
		return nil, unavailable()
	}
	b, m, err := liveBot(ctx, s.db, i.BotId)
	if err != nil {
		return nil, err
	}
	if err = permissions(b, r); err != nil {
		return nil, err
	}
	if i.Mode != int64(r.ReceiveMode) || i.CanSendMessage != r.CanSendMessage {
		i.Boundary, err = s.boundary(ctx, b, i)
		if err != nil {
			return nil, err
		}
		i.Mode = int64(r.ReceiveMode)
		i.CanSendMessage = r.CanSendMessage
		i.Epoch++
		err = s.deliveryTx(ctx, func(tx *db.Tx) error {
			res, e := tx.Update(ctx, i, db.Set{"mode": i.Mode, "can_send_message": i.CanSendMessage, "boundary": i.Boundary, "epoch": i.Epoch}, eq("id", i.Id), eq("epoch", i.Epoch-1))
			if e != nil {
				return e
			}
			if res.RowsAffected != 1 {
				return conflict()
			}
			if e = s.lifecycle(ctx, tx, b, m, i, "installation.updated"); e != nil {
				return e
			}
			return s.invalidate(ctx, s.installGuard(i.Id), i.Epoch)
		})
		if err != nil {
			return nil, err
		}
	}
	return &pb.InstallationResponse{Installation: installed(b, m, i)}, nil
}

func (s *Server) RemoveBot(ctx context.Context, r *pb.InstallRequest) (*pb.InstallationResponse, error) {
	i, _, err := s.authorize(ctx, r.SessionToken, r.InstallationId, true)
	if err != nil {
		return nil, err
	}
	b, err := findBot(ctx, s.db, i.BotId)
	if err != nil {
		return nil, err
	}
	if i.Active {
		err = s.deliveryTx(ctx, func(tx *db.Tx) error {
			res, e := tx.Update(ctx, i, db.Set{"active": false, "epoch": i.Epoch + 1}, eq("id", i.Id), eq("epoch", i.Epoch))
			if e != nil {
				return e
			}
			if res.RowsAffected != 1 {
				return conflict()
			}
			m, e := activeMerchant(ctx, tx, b.MerchantId)
			if denied(e) || b.Banned || b.Disabled {
				return s.invalidate(ctx, s.installGuard(i.Id), i.Epoch+1)
			}
			if e != nil {
				return e
			}
			removed := *i
			removed.Epoch++
			if e = s.lifecycle(ctx, tx, b, m, &removed, "installation.removed"); e != nil {
				return e
			}
			return s.invalidate(ctx, s.installGuard(i.Id), removed.Epoch)
		})
		if err != nil {
			return nil, err
		}
	}
	if err = s.link(ctx, r.SessionToken, b, i, false); err != nil {
		return nil, err
	}
	_, err = s.db.Delete(ctx, i, eq("id", i.Id), eq("active", false))
	return &pb.InstallationResponse{}, err
}

func (s *Server) ListInstallations(ctx context.Context, r *pb.InstallRequest) (*pb.InstallationsResponse, error) {
	target, err := s.access(ctx, r.SessionToken, r.GroupId, false)
	if err != nil {
		return nil, err
	}
	if r.GroupId != "" {
		target = 0
	}
	var rows []model.Installation
	if err = s.db.Select(ctx, &rows, db.Query{Where: []db.Where{eq("target_id", target), eq("group_id", r.GroupId), eq("active", true)}}); err != nil {
		return nil, err
	}
	out := &pb.InstallationsResponse{}
	for j := range rows {
		i := &rows[j]
		b, e := findBot(ctx, s.db, i.BotId)
		if e != nil {
			return nil, e
		}
		m, e := db.First[model.Merchant](ctx, s.db, eq("id", b.MerchantId))
		if e != nil {
			return nil, e
		}
		if m == nil {
			continue
		}
		v := installed(b, m, i)
		v.Bot.Disabled = v.Bot.Disabled || m.Disabled
		out.Installations = append(out.Installations, v)
	}
	return out, nil
}

func (s *Server) ListMyInstallations(ctx context.Context, r *pb.SessionRequest) (*pb.InstallationsResponse, error) {
	b, _, err := s.program(ctx, r.SessionToken)
	if err != nil {
		return nil, err
	}
	var rows []model.Installation
	if err = s.db.Select(ctx, &rows, db.Query{Where: []db.Where{eq("bot_id", b.Id), eq("active", true)}}); err != nil {
		return nil, err
	}
	out := &pb.InstallationsResponse{}
	for j := range rows {
		out.Installations = append(out.Installations, external(&rows[j]))
	}
	return out, nil
}
