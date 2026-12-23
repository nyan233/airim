package admin

import (
	"context"
	"log/slog"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/admin/client/model"
	"github.com/nyan233/airim/service/admin/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"golang.org/x/crypto/bcrypt"
)

const (
	usersRead  = "admin.users.read"
	usersWrite = "admin.users.write"
	rolesRead  = "admin.roles.read"
	infraRead  = "admin.infra.read"
	logsRead   = "admin.infra.logs.read"
	tracesRead = "admin.infra.traces.read"
)

func audit(ctx context.Context, actor int64, action string, target any, reason string) {
	slog.InfoContext(ctx, "admin action committed", "admin_id", actor, "action", action, "target", target, "reason", reason)
}

func (s *Server) CreateAccount(ctx context.Context, req *pb.CreateAccountRequest) (*pb.AccountResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), "")
	if err != nil {
		return nil, err
	}
	name := accountName(req.GetAccount())
	if name == rootAccount || !accountPattern.MatchString(name) || !validNewPassword(req.GetPassword()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid administrator account or temporary password")
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		return nil, err
	}
	out := &pb.AccountResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		found, err := db.First[model.Account](ctx, tx, eq("account", name))
		if err != nil {
			return err
		}
		if found != nil {
			return reject(pb.ErrorCode_ADMIN_CONFLICT, "administrator account already exists")
		}
		row := &model.Account{Account: name, PasswordHash: string(hash), MustChangePassword: true, AuthVersion: 1}
		result, err := tx.Insert(ctx, row, "account", "password_hash", "must_change_password", "disabled", "auth_version")
		if err != nil {
			return err
		}
		row.Id = result.LastInsertID
		out.Account = accountView(row)
		return nil
	})
	if err == nil {
		audit(ctx, actor.Id, "create_account", out.Account.Id, "")
	}
	return out, err
}

func (s *Server) ListAccounts(ctx context.Context, req *pb.ListAccountsRequest) (*pb.AccountsResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), ""); err != nil {
		return nil, err
	}
	limit, err := pageLimit(req.GetLimit(), req.GetAfterId())
	if err != nil {
		return nil, err
	}
	size := limit + 1
	var rows []model.Account
	err = s.db.Select(ctx, &rows, db.Query{
		Columns: []string{"id", "account", "disabled", "must_change_password"},
		Where:   []db.Where{{Column: "id", Comparison: db.Greater, Value: req.GetAfterId()}}, Order: []db.Order{{Column: "id"}}, Limit: &size,
	})
	if err != nil {
		return nil, err
	}
	out := &pb.AccountsResponse{}
	if len(rows) > int(limit) {
		rows = rows[:limit]
		out.NextAfterId = rows[limit-1].Id
	}
	for i := range rows {
		out.Accounts = append(out.Accounts, accountView(&rows[i]))
	}
	return out, nil
}

func accountByID(ctx context.Context, from db.Selector, id int64) (*model.Account, error) {
	if id <= 0 {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid administrator ID")
	}
	account, err := db.First[model.Account](ctx, from, eq("id", id))
	if err == nil && account == nil {
		err = reject(pb.ErrorCode_ADMIN_NOT_FOUND, "administrator account not found")
	}
	return account, err
}

func (s *Server) SetAccountDisabled(ctx context.Context, req *pb.SetAccountDisabledRequest) (*pb.AccountResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), "")
	if err != nil {
		return nil, err
	}
	if !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "reason required")
	}
	out := &pb.AccountResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		account, err := accountByID(ctx, tx, req.GetAccountId())
		if err != nil {
			return err
		}
		if account.Account == rootAccount {
			return reject(pb.ErrorCode_ADMIN_FORBIDDEN, "root account is protected")
		}
		if req.Disabled != account.Disabled {
			account.Disabled = req.Disabled
			account.AuthVersion++
			if _, err := tx.Update(ctx, account, db.Set{"disabled": account.Disabled, "auth_version": account.AuthVersion}, eq("id", account.Id)); err != nil {
				return err
			}
			if err := s.revokeSessions(ctx, tx, account.Id); err != nil {
				return err
			}
		}
		out.Account = accountView(account)
		return nil
	})
	if err == nil {
		audit(ctx, actor.Id, "set_account_disabled", req.AccountId, req.Reason)
	}
	return out, err
}

func (s *Server) GetUser(ctx context.Context, req *pb.UserRequest) (*pb.UserResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), usersRead); err != nil {
		return nil, err
	}
	out, err := s.users.AdminGetUser(ctx, &userpb.AdminGetUserRequest{UserId: req.GetUserId()})
	return &pb.UserResponse{User: out.GetUser()}, err
}

func (s *Server) ListUsers(ctx context.Context, req *pb.ListUsersRequest) (*pb.UsersResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), usersRead); err != nil {
		return nil, err
	}
	out, err := s.users.AdminListUsers(ctx, &userpb.AdminListUsersRequest{AfterId: req.GetAfterId(), Limit: req.GetLimit(), Account: req.GetAccount()})
	return &pb.UsersResponse{Users: out.GetUsers(), NextAfterId: out.GetNextAfterId()}, err
}

func (s *Server) UpdateUser(ctx context.Context, req *pb.UpdateUserRequest) (*pb.UserResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), usersWrite)
	if err != nil {
		return nil, err
	}
	if !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "reason required")
	}
	out, err := s.users.AdminUpdateUser(ctx, &userpb.AdminUpdateUserRequest{UserId: req.UserId, Name: req.Name,
		Disabled: req.Disabled, RevokeSessions: req.RevokeSessions})
	if err == nil {
		audit(ctx, actor.Id, "update_im_user", req.UserId, req.Reason)
	}
	return &pb.UserResponse{User: out.GetUser()}, err
}
