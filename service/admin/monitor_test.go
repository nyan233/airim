package admin

import (
	"testing"

	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
)

func TestMonitorRole(t *testing.T) {
	edit := &permissionpb.Decision{Permission: "admin.monitor.edit", Allowed: true}
	admin := &permissionpb.Decision{Permission: "admin.monitor.admin", Allowed: true}
	denied := &permissionpb.Decision{Permission: "admin.monitor.admin"}
	for _, tc := range []struct {
		grants []*permissionpb.Decision
		want   string
	}{
		{nil, "Viewer"},
		{[]*permissionpb.Decision{denied, {Permission: "admin.roles.read", Allowed: true}}, "Viewer"},
		{[]*permissionpb.Decision{denied, edit}, "Editor"},
		{[]*permissionpb.Decision{admin, edit}, "Admin"},
		{[]*permissionpb.Decision{edit, admin}, "Admin"},
	} {
		if got := monitorRole(tc.grants); got != tc.want {
			t.Errorf("monitorRole returned %s, want %s", got, tc.want)
		}
	}
}
