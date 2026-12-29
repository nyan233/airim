package user

import (
	"context"
	"errors"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

var ErrAccountDisabled = errors.New("account disabled")

func requireAdmin(ctx context.Context) error {
	if rpc.HeadersFromContext(ctx).FromService != "admin" {
		return reject(pb.ErrorCode_USER_FORBIDDEN, "admin service required")
	}
	return nil
}

func accountControl(ctx context.Context, from db.Selector, id int64) (*model.AccountControl, error) {
	return db.First[model.AccountControl](ctx, from, equals("user_id", id))
}

func requireActiveAccount(ctx context.Context, from db.Selector, id int64) error {
	control, err := accountControl(ctx, from, id)
	if err != nil {
		return err
	}
	if control != nil && control.Disabled {
		return ErrAccountDisabled
	}
	return nil
}

// A session issuance and an administrative revoke both write this row so a
// concurrent login cannot be committed from a snapshot taken before a revoke.
func fenceSessionIssuance(ctx context.Context, tx *db.Tx, id int64) error {
	control, err := accountControl(ctx, tx, id)
	if err != nil {
		return err
	}
	if control != nil && control.Disabled {
		return ErrAccountDisabled
	}
	return saveAccountControl(ctx, tx, id, control, false)
}

func saveAccountControl(ctx context.Context, tx *db.Tx, id int64, control *model.AccountControl, disabled bool) error {
	if control == nil {
		_, err := tx.Insert(ctx, &model.AccountControl{UserId: id, Disabled: disabled, Version: 1})
		return err
	}
	control.Disabled = disabled
	control.Version++
	_, err := tx.Update(ctx, control, db.Set{"disabled": control.Disabled, "version": control.Version}, equals("user_id", id))
	return err
}

func (s *Server) getManagedUser(ctx context.Context, tx *db.Tx, id int64) (*model.User, *model.AccountControl, error) {
	row, err := db.First[model.User](ctx, tx, equals("id", id))
	if err != nil {
		return nil, nil, err
	}
	if row == nil {
		return nil, nil, ErrNotFound
	}
	control, err := accountControl(ctx, tx, id)
	return row, control, err
}

func (s *Server) managedView(row *model.User, control *model.AccountControl) *pb.ManagedUser {
	return &pb.ManagedUser{Profile: s.toProfile(row), Account: row.Account, Disabled: control != nil && control.Disabled}
}

func (s *Server) AdminGetUser(ctx context.Context, req *pb.AdminGetUserRequest) (*pb.AdminUserResponse, error) {
	if err := requireAdmin(ctx); err != nil {
		return nil, err
	}
	if req.GetUserId() <= 0 {
		return nil, ErrInvalidArgument
	}
	out := &pb.AdminUserResponse{}
	err := s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		row, control, err := s.getManagedUser(ctx, tx, req.UserId)
		if err != nil {
			return err
		}
		out.User = s.managedView(row, control)
		return nil
	})
	return out, err
}

func (s *Server) AdminListUsers(ctx context.Context, req *pb.AdminListUsersRequest) (*pb.AdminUsersResponse, error) {
	if err := requireAdmin(ctx); err != nil {
		return nil, err
	}
	limit := req.GetLimit()
	if limit > 100 || req.GetAfterId() < 0 {
		return nil, ErrInvalidArgument
	}
	if limit == 0 {
		limit = 25
	}
	where := []db.Where{{Column: "id", Comparison: db.Greater, Value: req.GetAfterId()}}
	if req.GetAccount() != "" {
		account, err := normalizeAccount(req.Account)
		if err != nil {
			return nil, err
		}
		where = append(where, equals("account", account))
	}
	size := limit + 1
	out := &pb.AdminUsersResponse{}
	err := s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		var rows []model.User
		cols := []string{"id", "account", "name", "avatar_url", "gender", "signature", "mood", "created_at", "updated_at"}
		if err := tx.Select(ctx, &rows, db.Query{Columns: cols, Where: where, Order: []db.Order{{Column: "id"}}, Limit: &size}); err != nil {
			return err
		}
		if len(rows) > int(limit) {
			rows = rows[:limit]
			out.NextAfterId = rows[limit-1].Id
		}
		for i := range rows {
			control, err := accountControl(ctx, tx, rows[i].Id)
			if err != nil {
				return err
			}
			out.Users = append(out.Users, s.managedView(&rows[i], control))
		}
		return nil
	})
	return out, err
}

func (s *Server) AdminUpdateUser(ctx context.Context, req *pb.AdminUpdateUserRequest) (*pb.AdminUserResponse, error) {
	if err := requireAdmin(ctx); err != nil {
		return nil, err
	}
	if req.GetUserId() <= 0 || (req.Name == nil && req.Disabled == nil && !req.RevokeSessions) {
		return nil, ErrInvalidArgument
	}
	out := &pb.AdminUserResponse{}
	err := s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		row, control, err := s.getManagedUser(ctx, tx, req.UserId)
		if err != nil {
			return err
		}
		if req.Name != nil {
			name, err := normalizeName(*req.Name, row.Account)
			if err != nil {
				return err
			}
			row.Name, row.UpdatedAt = name, s.now().Unix()
			if _, err := tx.Update(ctx, row, db.Set{"name": row.Name, "updated_at": row.UpdatedAt}, equals("id", row.Id)); err != nil {
				return err
			}
		}
		disabled := control != nil && control.Disabled
		if req.Disabled != nil {
			disabled = *req.Disabled
		}
		if req.Disabled != nil || req.RevokeSessions {
			if err := saveAccountControl(ctx, tx, row.Id, control, disabled); err != nil {
				return err
			}
		}
		if req.GetDisabled() || req.RevokeSessions {
			if err := s.revokeUserSessions(ctx, tx, row.Id); err != nil {
				return err
			}
		}
		out.User = s.managedView(row, control)
		out.User.Disabled = disabled
		return nil
	})
	if err == nil && (req.GetDisabled() || req.RevokeSessions) {
		s.disconnectInactive(req.UserId, "")
	}
	return out, err
}

func (s *Server) revokeUserSessions(ctx context.Context, tx *db.Tx, userID int64) error {
	var sessions []model.Session
	if err := tx.Select(ctx, &sessions, db.Query{Columns: []string{"token_hash"}, Where: []db.Where{equals("user_id", userID)}}); err != nil {
		return err
	}
	for _, session := range sessions {
		if err := s.revokeSession(ctx, session.TokenHash); err != nil {
			return err
		}
		if _, err := tx.Delete(ctx, &model.SessionDevice{}, equals("token_hash", session.TokenHash)); err != nil {
			return err
		}
	}
	if _, err := tx.Delete(ctx, &model.PushEndpoint{}, equals("user_id", userID)); err != nil {
		return err
	}
	_, err := tx.Delete(ctx, &model.Session{}, equals("user_id", userID))
	return err
}
