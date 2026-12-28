package user

import (
	"errors"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestChatDefaultsAndOverrides(t *testing.T) {
	dbtest.Isolate(t)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1"})
	peer := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "2", RBACKey: "im:2"})
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	// Start with the pre-upgrade schema, including an explicit opt-out.
	if err := orm.Migrate(ctx, `CREATE TABLE user_conversation_preferences (
		record_key TEXT PRIMARY KEY, user_id INTEGER NOT NULL, peer_id INTEGER NOT NULL,
		pinned BOOLEAN NOT NULL, muted BOOLEAN NOT NULL, hidden BOOLEAN NOT NULL,
		blocked BOOLEAN NOT NULL, share_read_receipts BOOLEAN NOT NULL)`,
		`INSERT INTO user_conversation_preferences VALUES ('1:3', 1, 3, true, false, false, false, false)`); err != nil {
		t.Fatal(err)
	}
	for range 2 {
		if err := migrate(ctx, orm); err != nil {
			t.Fatal(err)
		}
	}
	for i, account := range []string{"alice", "bob", "carol", "bot:bot_0123456789abcdef0123456789abcdef"} {
		if _, err := orm.Insert(ctx, &model.User{Id: int64(i + 1), Account: account}); err != nil {
			t.Fatal(err)
		}
	}
	bus := new(policyBus)
	s := &Server{orm: orm, store: &databaseStore{orm: orm}, now: time.Now, notifications: mq.NewNotifications(bus, ServiceName, policyEvent)}
	get := func(id int64) *pb.ConversationPreferences {
		t.Helper()
		got, err := s.GetConversationPreferences(ctx, &pb.GetConversationPreferencesRequest{PeerId: id})
		if err != nil {
			t.Fatal(err)
		}
		return got.Preferences
	}
	set := func(req *pb.SetConversationPreferencesRequest) *pb.ConversationPreferences {
		t.Helper()
		req.PeerId = 2
		got, err := s.SetConversationPreferences(ctx, req)
		if err != nil || !proto.Equal(got.GetPreferences(), get(2)) {
			t.Fatalf("set %v: %v, %v", req, got, err)
		}
		return got.Preferences
	}
	noRow := func() {
		t.Helper()
		if v, err := db.First[model.Preference](ctx, orm, equals("record_key", "1:2")); err != nil || v != nil {
			t.Fatalf("unexpected conversation row: %v, %v", v, err)
		}
	}
	policy := func(receipts, e2ee bool) {
		t.Helper()
		got, err := s.GetChatPolicy(ctx, &pb.ChatPolicyRequest{UserId: 1, PeerId: 2})
		if err != nil || got.ShareReadReceipts != receipts || got.RequireE2Ee != e2ee {
			t.Fatalf("policy: %v, %v", got, err)
		}
	}
	on, off := proto.Bool(true), proto.Bool(false)
	if v, err := s.GetChatDefaults(ctx, &pb.GetChatDefaultsRequest{}); err != nil || !proto.Equal(v.Defaults, &pb.ChatDefaults{}) {
		t.Fatal(v, err)
	}
	if _, err := s.SetChatDefaults(ctx, &pb.SetChatDefaultsRequest{ShareReadReceipts: on}); err != nil {
		t.Fatal(err)
	}
	if v, err := s.SetChatDefaults(ctx, &pb.SetChatDefaultsRequest{E2Ee: on}); err != nil || !v.Defaults.ShareReadReceipts || !v.Defaults.E2Ee {
		t.Fatal(v, err)
	}
	if v := get(2); !v.ShareReadReceipts || !v.E2Ee || v.ShareReadReceiptsOverridden || v.E2EeOverridden {
		t.Fatal(v)
	}
	if v := get(3); v.ShareReadReceipts || !v.ShareReadReceiptsOverridden || !v.E2Ee || !v.Pinned {
		t.Fatalf("legacy settings: %v", v)
	}
	if v := get(4); v.ShareReadReceipts || v.E2Ee {
		t.Fatalf("bot inherited: %v", v)
	}
	set(&pb.SetConversationPreferencesRequest{E2Ee: on, ShareReadReceipts: on})
	noRow()
	policy(false, true)
	if _, err := s.SetChatDefaults(peer, &pb.SetChatDefaultsRequest{ShareReadReceipts: on}); err != nil {
		t.Fatal(err)
	}
	policy(true, true)
	if v, err := s.GetChatPolicy(ctx, &pb.ChatPolicyRequest{UserId: 2, PeerId: 1}); err != nil || v.RequireE2Ee || !v.ShareReadReceipts {
		t.Fatal(v, err)
	}
	if v := set(&pb.SetConversationPreferencesRequest{ShareReadReceipts: off}); !v.ShareReadReceiptsOverridden || v.E2EeOverridden {
		t.Fatal(v)
	}
	policy(false, true)
	if _, err := s.SetChatDefaults(ctx, &pb.SetChatDefaultsRequest{E2Ee: off}); err != nil {
		t.Fatal(err)
	}
	policy(false, false)
	set(&pb.SetConversationPreferencesRequest{E2Ee: on})
	policy(false, true)
	set(&pb.SetConversationPreferencesRequest{InheritShareReadReceipts: true})
	policy(true, true)
	set(&pb.SetConversationPreferencesRequest{InheritE2Ee: true})
	noRow()
	policy(true, false)
	set(&pb.SetConversationPreferencesRequest{Muted: on})
	if _, err := s.SetChatDefaults(ctx, &pb.SetChatDefaultsRequest{E2Ee: on}); err != nil {
		t.Fatal(err)
	}
	if v := get(2); !v.Muted || !v.E2Ee || !v.ShareReadReceipts || v.E2EeOverridden || v.ShareReadReceiptsOverridden {
		t.Fatal(v)
	}
	if v := set(&pb.SetConversationPreferencesRequest{E2Ee: off}); v.E2Ee || !v.E2EeOverridden {
		t.Fatal(v)
	}
	policy(true, false)
	if len(bus.events) != 0 {
		t.Fatal("privacy change sent a block notification")
	}
	set(&pb.SetConversationPreferencesRequest{Blocked: on, Muted: off, InheritE2Ee: true})
	policy(false, true)
	set(&pb.SetConversationPreferencesRequest{Blocked: off})
	if p, err := s.GetChatPolicy(ctx, &pb.ChatPolicyRequest{UserId: 1, PeerId: 2}); err != nil || p.BlockVersion != 2 || !p.ShareReadReceipts {
		t.Fatal(p, err)
	}
	for _, req := range []*pb.SetConversationPreferencesRequest{
		{GroupId: "group", E2Ee: on}, {GroupId: "group", InheritShareReadReceipts: true},
		{PeerId: 2, InheritE2Ee: true, E2Ee: off}, {PeerId: 4, E2Ee: on},
	} {
		if _, err := s.SetConversationPreferences(ctx, req); !errors.Is(err, ErrInvalidArgument) {
			t.Fatalf("invalid request %v: %v", req, err)
		}
	}
}
