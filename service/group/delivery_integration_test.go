//go:build integration

package group

import (
	"testing"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/service/group/client/model"
	"github.com/nyan233/airim/service/group/client/pb"
)

func TestGroupPushPromotion(t *testing.T) {
	dbtest.Isolate(t)
	t.Setenv("AIRIM_GROUP_DIRECT_LIMIT", "100")
	ctx := t.Context()
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()

	const group = "g_00000000000000000000000000000001"
	const small = "g_00000000000000000000000000000002"
	for _, g := range []model.Group{
		{Id: group, OwnerId: 1, RequestId: group, MemberCount: 100},
		{Id: small, OwnerId: 1, RequestId: small, MemberCount: 1},
	} {
		if _, err := s.db.Insert(ctx, &g); err != nil {
			t.Fatal(err)
		}
		for uid := int64(1); uid <= g.MemberCount; uid++ {
			m := &model.Member{Key: memberKey(g.Id, uid), UserId: uid, GroupId: g.Id, Role: 1}
			if _, err := s.db.Insert(ctx, m); err != nil {
				t.Fatal(err)
			}
		}
	}
	targets := func() *pb.PushTarget {
		t.Helper()
		r, err := s.ResolvePushTargets(ctx, &pb.PushTargetsRequest{GroupIds: []string{group, small}})
		if err != nil {
			t.Fatal(err)
		}
		if r.Groups[group] == nil || len(r.Groups[small].GetUserIds()) != 1 {
			t.Fatal(r)
		}
		return r.Groups[group]
	}
	if g := targets(); g.Subscription || g.Paginated || len(g.UserIds) != 100 {
		t.Fatal(g)
	}
	if snap, err := s.snapshot(ctx, 1); err != nil || len(snap.Topics) != 0 {
		t.Fatal(snap, err)
	}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		subscribed, err := s.changeCount(ctx, tx, group, 1)
		if err != nil {
			return err
		}
		m := &model.Member{Key: memberKey(group, 101), UserId: 101, GroupId: group, Role: 1, Subscribed: subscribed}
		if _, err = tx.Insert(ctx, m); err != nil {
			return err
		}
		return subscriptionChanged(ctx, tx, 101, subscribed, true)
	})
	if err != nil {
		t.Fatal(err)
	}
	for _, uid := range []int64{1, 100, 101} {
		snap, err := s.snapshot(ctx, uid)
		if err != nil || len(snap.Topics) != 1 || snap.Topics[0] != group || snap.Version != 1 {
			t.Fatal(snap, err)
		}
	}
	// The last old member still needs their first subscription.
	if _, err = s.db.Raw(ctx, "UPDATE group_subscription_state SET pending=false WHERE user_id<>100"); err != nil {
		t.Fatal(err)
	}
	if err = s.finishPromotions(ctx); err != nil {
		t.Fatal(err)
	}
	if g := targets(); g.Subscription || !g.Paginated || len(g.UserIds) != 0 {
		t.Fatal(g)
	}
	if _, err = s.db.Raw(ctx, "UPDATE group_subscription_state SET pending=false WHERE user_id=100"); err != nil {
		t.Fatal(err)
	}
	if err = s.finishPromotions(ctx); err != nil {
		t.Fatal(err)
	}
	if g := targets(); !g.Subscription || g.Paginated || len(g.UserIds) != 0 {
		t.Fatal(g)
	}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		if _, err := s.changeCount(ctx, tx, group, -1); err != nil {
			return err
		}
		_, err := tx.Delete(ctx, &model.Member{}, eq("record_key", memberKey(group, 101)))
		return err
	})
	if err != nil {
		t.Fatal(err)
	}
	if g := targets(); !g.Subscription {
		t.Fatal("premature downgrade after removing member")
	}
	if s.directTargets.Load() != 5 || s.directMembers.Load() != 104 ||
		s.pagedTargets.Load() != 1 || s.subscriptionTargets.Load() != 2 {
		t.Fatal("delivery counters must count each group returned by a successful lookup")
	}
}
