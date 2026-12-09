package admin

import (
	"context"

	permission "github.com/nyan233/airim/infra/service/permission/client"
	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
)

func (s *Server) GetRole(ctx context.Context, req *pb.GetRoleRequest) (*pb.RoleResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), rolesRead); err != nil {
		return nil, err
	}
	out, err := s.permissions.GetRole(ctx, &permissionpb.GetRoleRequest{RoleId: req.GetRoleId()})
	return &pb.RoleResponse{Role: out.GetRole()}, err
}

func (s *Server) ListRoles(ctx context.Context, req *pb.ListRolesRequest) (*pb.RolesResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), rolesRead); err != nil {
		return nil, err
	}
	options := req.GetOptions()
	if options == nil {
		options = &permissionpb.ListRolesRequest{}
	}
	out, err := s.permissions.ListRoles(ctx, options)
	return &pb.RolesResponse{Roles: out.GetRoles(), NextAfterRoleId: out.GetNextAfterRoleId()}, err
}

func (s *Server) PutRole(ctx context.Context, req *pb.PutRoleRequest) (*pb.RoleResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), "")
	if err != nil {
		return nil, err
	}
	if req.GetRole() == nil || !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "role and reason required")
	}
	out, err := s.permissions.PutRole(ctx, req.Role)
	if err == nil {
		audit(ctx, actor.Id, "put_role", req.Role.RoleId, req.Reason)
	}
	return &pb.RoleResponse{Role: out.GetRole()}, err
}

func (s *Server) DeleteRole(ctx context.Context, req *pb.DeleteRoleRequest) (*pb.RoleResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), "")
	if err != nil {
		return nil, err
	}
	if req.GetRole() == nil || !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "role and reason required")
	}
	out, err := s.permissions.DeleteRole(ctx, req.Role)
	if err == nil {
		audit(ctx, actor.Id, "delete_role", req.Role.RoleId, req.Reason)
	}
	return &pb.RoleResponse{Role: out.GetRole()}, err
}

func (s *Server) GetAccountRole(ctx context.Context, req *pb.AccountRoleRequest) (*pb.AccountRoleResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), rolesRead); err != nil {
		return nil, err
	}
	account, err := accountByID(ctx, s.db, req.GetAccountId())
	if err != nil {
		return nil, err
	}
	if account.Account == rootAccount {
		return &pb.AccountRoleResponse{AccountId: account.Id, RoleId: permission.RoleSuperadmin}, nil
	}
	out, err := s.permissions.GetSubject(ctx, &permissionpb.GetSubjectRequest{Key: subjectKey(account.Id)})
	return &pb.AccountRoleResponse{AccountId: account.Id, RoleId: out.GetSubject().GetRoleId(), Version: out.GetSubject().GetVersion()}, err
}

func (s *Server) SetAccountRole(ctx context.Context, req *pb.SetAccountRoleRequest) (*pb.AccountRoleResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), "")
	if err != nil {
		return nil, err
	}
	if !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "reason required")
	}
	account, err := accountByID(ctx, s.db, req.GetAccountId())
	if err != nil {
		return nil, err
	}
	if account.Account == rootAccount || req.RoleId == permission.RoleSuperadmin {
		return nil, reject(pb.ErrorCode_ADMIN_FORBIDDEN, "root role is protected")
	}
	out, err := s.permissions.SetSubjectRole(ctx, &permissionpb.SetSubjectRoleRequest{
		Key: subjectKey(account.Id), RoleId: req.RoleId, ExpectedVersion: req.ExpectedVersion,
	})
	if err == nil {
		audit(ctx, actor.Id, "set_account_role", account.Id, req.Reason)
	}
	return &pb.AccountRoleResponse{AccountId: account.Id, RoleId: out.GetSubject().GetRoleId(), Version: out.GetSubject().GetVersion()}, err
}
