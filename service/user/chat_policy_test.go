package user

import (
	"errors"
	"testing"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestPostgresChatPolicy(t *testing.T) {
	dbtest.Isolate(t)
	ctx := t.Context()
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	if err := migrate(ctx, orm); err != nil {
		t.Fatal(err)
	}
	s := &Server{orm: orm}
	req := &pb.ChatPolicyRequest{UserId: 1, PeerId: 2}
	check := func(blocked, read bool, version int64) {
		t.Helper()
		got, err := s.GetChatPolicy(ctx, req)
		if err != nil || got.PeerIsBot == nil || got.GetPeerIsBot() || got.Blocked != blocked || got.ShareReadReceipts != read || got.BlockVersion != version {
			t.Fatalf("policy: %v, %v", got, err)
		}
	}
	if _, err = s.GetChatPolicy(ctx, req); !errors.Is(err, ErrNotFound) {
		t.Fatalf("missing peer: %v", err)
	}
	insert := func(row db.Model) {
		t.Helper()
		if _, err := orm.Insert(ctx, row); err != nil {
			t.Fatal(err)
		}
	}
	insert(&model.User{Id: 2, Account: "peer"})
	check(false, false, 0)
	insert(&model.User{Id: 3, Account: "bot:bot_0123456789abcdef0123456789abcdef"})
	if got, err := s.GetChatPolicy(ctx, &pb.ChatPolicyRequest{UserId: 2, PeerId: 3}); err != nil || !got.GetPeerIsBot() {
		t.Fatalf("bot recipient: %v, %v", got, err)
	}
	if got, err := s.GetChatPolicy(ctx, &pb.ChatPolicyRequest{UserId: 3, PeerId: 2}); err != nil || got.PeerIsBot == nil || got.GetPeerIsBot() {
		t.Fatalf("human recipient: %v, %v", got, err)
	}
	insert(&model.Preference{Key: "1:2", UserId: 1, PeerId: 2, ShareReadReceipts: proto.Bool(true), BlockVersion: 2})
	check(false, false, 2)
	insert(&model.Preference{Key: "2:1", UserId: 2, PeerId: 1, ShareReadReceipts: proto.Bool(true), BlockVersion: 3})
	check(false, true, 5)
	for _, key := range []string{"1:2", "2:1"} {
		for _, blocked := range []bool{true, false} {
			if _, err := orm.Update(ctx, &model.Preference{}, db.Set{"blocked": blocked}, equals("record_key", key)); err != nil {
				t.Fatal(err)
			}
			check(blocked, !blocked, 5)
		}
	}
	for _, id := range []int64{1, 2} {
		insert(&model.AccountControl{UserId: id, Disabled: true})
		if _, err := s.GetChatPolicy(ctx, req); !errors.Is(err, ErrAccountDisabled) {
			t.Fatalf("disabled %d: %v", id, err)
		}
		if _, err := orm.Update(ctx, &model.AccountControl{}, db.Set{"disabled": false}, equals("user_id", id)); err != nil {
			t.Fatal(err)
		}
		check(false, true, 5)
	}
	if _, err := s.GetChatPolicy(rpc.WithHeaders(ctx, rpc.Headers{FromService: "gateway"}), req); err == nil {
		t.Fatal("accepted gateway caller")
	}
}
