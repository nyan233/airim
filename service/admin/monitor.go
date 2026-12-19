package admin

import (
	"context"
	"strconv"

	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
)

// GetMonitorAccess is called for every proxied request, including after a
// role change. The login is independent of mutable names and Grafana's admin.
func (s *Server) GetMonitorAccess(ctx context.Context, req *pb.SessionRequest) (*pb.MonitorIdentityResponse, error) {
	account, err := s.authorize(ctx, req.GetSessionToken(), infraRead)
	if err != nil {
		return nil, err
	}
	role := "Admin"
	if account.Account != rootAccount {
		grants, err := s.permissions.Check(ctx, &permissionpb.CheckRequest{
			Key: subjectKey(account.Id), Permissions: []string{"admin.monitor.edit", "admin.monitor.admin"},
		})
		if err != nil {
			return nil, err
		}
		role = monitorRole(grants.GetDecisions())
	}
	return &pb.MonitorIdentityResponse{Login: "airim-admin-" + strconv.FormatInt(account.Id, 10), Role: role}, nil
}

func monitorRole(grants []*permissionpb.Decision) string {
	role := "Viewer"
	for _, grant := range grants {
		if grant.GetAllowed() {
			switch grant.GetPermission() {
			case "admin.monitor.admin":
				return "Admin"
			case "admin.monitor.edit":
				role = "Editor"
			}
		}
	}
	return role
}
