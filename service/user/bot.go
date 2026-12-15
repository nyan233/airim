package user

import (
	"context"
	"regexp"

	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

var botID = regexp.MustCompile("^bot_[0-9a-f]{32}$")

// ':' is outside the registration and login alphabet. Bot accounts never
// get a usable password or IM session, including on a repeated provision.
func (s *Server) CreateBotAccount(ctx context.Context, req *pb.CreateBotAccountRequest) (*pb.ProfileResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "bot" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "bot service required")
	}
	if !botID.MatchString(req.GetBotId()) || len(req.AvatarUrl) > maxAvatarURLBytes {
		return nil, ErrInvalidArgument
	}
	name, err := normalizeName(req.Name, "")
	if err != nil {
		return nil, err
	}
	sign, err := normalizeSignature(req.Description)
	if err != nil {
		return nil, err
	}
	now := s.now().Unix()
	account := "bot:" + req.BotId
	out := &pb.ProfileResponse{}
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		row, err := db.First[model.User](ctx, tx, equals("account", account))
		if err != nil {
			return err
		}
		if row == nil {
			row = &model.User{Account: account, Name: name, Signature: sign, AvatarUrl: req.AvatarUrl, CreatedAt: now, UpdatedAt: now, PasswordHash: "!"}
			result, err := tx.Insert(ctx, row, insertUserColumns...)
			if err != nil {
				return err
			}
			row.Id = result.LastInsertID
		} else if row.Name != name || row.Signature != sign || row.AvatarUrl != req.AvatarUrl {
			row.Name = name
			row.Signature = sign
			row.AvatarUrl = req.AvatarUrl
			row.UpdatedAt = now
			if _, err = tx.Update(ctx, row, db.Set{"name": name, "signature": sign, "avatar_url": req.AvatarUrl, "updated_at": now}, equals("id", row.Id)); err != nil {
				return err
			}
		}
		out.Profile = s.toProfile(row)
		return nil
	})
	return out, err
}
