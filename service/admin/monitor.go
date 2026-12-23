package admin

import (
	"context"
	"errors"
	"net/http"
	"strconv"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rawhttp"
	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
)

// GrafanaAuth rechecks the signed gateway identity against the durable session
// and current grants on every request. No token is accepted from the HTTP body.
func (s *Server) GrafanaAuth(ctx context.Context, _ *rawhttp.RawReq) (*rawhttp.RawRsp, error) {
	out, err := s.monitorIdentity(ctx)
	if err == nil {
		return out, nil
	}
	var remote *rpc.RemoteError
	if !errors.As(err, &remote) {
		return nil, err
	}
	code := http.StatusServiceUnavailable
	switch {
	case remote.Source == ServiceName && remote.Code == int32(pb.ErrorCode_ADMIN_UNAUTHENTICATED):
		code = http.StatusUnauthorized
	case remote.Source == ServiceName && (remote.Code == int32(pb.ErrorCode_ADMIN_FORBIDDEN) || remote.Code == int32(pb.ErrorCode_ADMIN_PASSWORD_CHANGE_REQUIRED)),
		remote.Source == "permission" && remote.Code == int32(permissionpb.ErrorCode_PERMISSION_DENIED):
		code = http.StatusForbidden
	}
	return &rawhttp.RawRsp{HttpCode: int32(code), Status: remote.Status()}, nil
}

func (s *Server) monitorIdentity(ctx context.Context) (*rawhttp.RawRsp, error) {
	if rpc.HeadersFromContext(ctx).FromService != "gateway" {
		return nil, unauthenticated()
	}
	account, err := s.operator(ctx, "")
	if err != nil {
		return nil, err
	}
	role := "Admin"
	if account.Account != rootAccount {
		// Read the prerequisite and both optional grants in one RBAC snapshot.
		grants, err := s.permissions.Check(ctx, &permissionpb.CheckRequest{
			Key: subjectKey(account.Id), Permissions: []string{infraRead, "admin.monitor.edit", "admin.monitor.admin"},
		})
		if err != nil {
			return nil, err
		}
		role = monitorRole(grants.GetDecisions())
		if role == "" {
			return nil, &rpc.RemoteError{Source: "permission", Code: int32(permissionpb.ErrorCode_PERMISSION_DENIED), Message: "permission denied"}
		}
	}
	return &rawhttp.RawRsp{HttpCode: 204, Headers: []*rawhttp.RawHeader{
		{Name: "X-WEBAUTH-USER", Value: "airim-admin-" + strconv.FormatInt(account.Id, 10)},
		{Name: "X-WEBAUTH-ROLE", Value: role},
	}}, nil
}

func monitorRole(grants []*permissionpb.Decision) string {
	var matched string
	var read, edit, admin bool
	for _, grant := range grants {
		if !grant.GetAllowed() {
			continue
		}
		if grant.MatchedRoleId == "" || (matched != "" && matched != grant.MatchedRoleId) {
			return ""
		}
		matched = grant.MatchedRoleId
		switch grant.Permission {
		case infraRead:
			read = true
		case "admin.monitor.admin":
			admin = true
		case "admin.monitor.edit":
			edit = true
		}
	}
	switch {
	case !read:
		return ""
	case admin:
		return "Admin"
	case edit:
		return "Editor"
	default:
		return "Viewer"
	}
}
