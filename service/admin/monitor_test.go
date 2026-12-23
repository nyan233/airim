package admin

import (
	"testing"

	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
)

func TestMonitorRole(t *testing.T) {
	read := &permissionpb.Decision{Permission: infraRead, Allowed: true, MatchedRoleId: "ops"}
	edit := &permissionpb.Decision{Permission: "admin.monitor.edit", Allowed: true, MatchedRoleId: "ops"}
	admin := &permissionpb.Decision{Permission: "admin.monitor.admin", Allowed: true, MatchedRoleId: "ops"}
	denied := &permissionpb.Decision{Permission: "admin.monitor.admin"}
	for _, tc := range []struct {
		grants []*permissionpb.Decision
		want   string
	}{
		{nil, ""},
		{[]*permissionpb.Decision{admin, edit}, ""},
		{[]*permissionpb.Decision{{Permission: infraRead}, admin}, ""},
		{[]*permissionpb.Decision{read, {Permission: "admin.monitor.admin", Allowed: true, MatchedRoleId: "other"}}, ""},
		{[]*permissionpb.Decision{read, denied}, "Viewer"},
		{[]*permissionpb.Decision{read, denied, edit}, "Editor"},
		{[]*permissionpb.Decision{read, admin, edit}, "Admin"},
		{[]*permissionpb.Decision{edit, admin, read}, "Admin"},
	} {
		if got := monitorRole(tc.grants); got != tc.want {
			t.Errorf("monitorRole returned %s, want %s", got, tc.want)
		}
	}
}
