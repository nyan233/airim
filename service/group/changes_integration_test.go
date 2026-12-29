//go:build integration

package group

import (
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/group/client/model"
	"github.com/nyan233/airim/service/group/client/pb"
	user "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
	"testing"
)

func TestManagementAndMembershipWindow(t *testing.T) {
	dbtest.Isolate(t)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	g := &model.Group{Id: "g_00000000000000000000000000000001", Name: "club", MemberCount: 3, OwnerId: 1, Revision: 1, ProfileVersion: 1, HistoryLimit: 100}
	if _, err = s.db.Insert(ctx, g); err != nil {
		t.Fatal(err)
	}
	for id := int64(1); id <= 3; id++ {
		row := newMember(g, id, &user.Profile{Name: "林夏"}, 120)
		row.Role = 4 - id
		if row.FirstVisibleMsgId != 21 {
			t.Fatal(row)
		}
		if _, err = s.db.Insert(ctx, row); err != nil {
			t.Fatal(err)
		}
	}
	got, err := s.Get(ctx, &pb.GroupRequest{GroupId: g.Id})
	if err != nil || got.Group.Self.Role != pb.Role_ROLE_OWNER || got.Group.GetNewMemberHistoryLimit() != 100 {
		t.Fatal(got, err)
	}
	u := &pb.UpdateRequest{GroupId: g.Id, RequestId: "update-001", NewMemberHistoryLimit: proto.Uint32(0), ExpectedVersion: proto.Int64(1)}
	for range 2 {
		v, e := s.Update(ctx, u)
		if e != nil || v.Group.GetNewMemberHistoryLimit() != 0 || v.Group.ProfileVersion != 2 {
			t.Fatal(v, e)
		}
	}
	u.Name = proto.String("different")
	if _, err = s.Update(ctx, u); err == nil {
		t.Fatal("reused id")
	}
	member := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "3"})
	if _, err = s.Update(member, &pb.UpdateRequest{GroupId: g.Id, Muted: proto.Bool(true)}); err == nil {
		t.Fatal("member changed policy")
	}
	if _, err = s.SetMyCard(member, &pb.CardRequest{GroupId: g.Id, Card: "小林", ExpectedVersion: proto.Int64(1)}); err != nil {
		t.Fatal(err)
	}
	r := &pb.MemberRequest{GroupId: g.Id, UserId: 3, RequestId: "remove-001", ExpectedVersion: proto.Int64(1)}
	if _, err = s.RemoveMember(ctx, r); err == nil {
		t.Fatal("stale removal")
	}
	r.ExpectedVersion = proto.Int64(3)
	if _, err = s.RemoveMember(ctx, r); err != nil {
		t.Fatal(err)
	}
	g.HistoryLimit = 0
	g.Revision = 5
	rejoined := newMember(g, 3, &user.Profile{Name: "林夏"}, 128)
	if _, err = s.db.Insert(ctx, rejoined); err != nil {
		t.Fatal(err)
	}
	if _, err = s.RemoveMember(ctx, r); err != nil {
		t.Fatal(err)
	}
	got, err = s.Get(member, &pb.GroupRequest{GroupId: g.Id})
	if err != nil || got.Group.Self.FirstVisibleMsgId != 129 {
		t.Fatal(got, err)
	}
	if _, err = s.lookup(ctx, g.Id, 1, []int64{2, 3}, true); err != nil {
		t.Fatal(err)
	}
	if _, err = s.lookup(ctx, g.Id, 1, []int64{2, 9}, true); err == nil {
		t.Fatal("unknown mention accepted")
	}
}
