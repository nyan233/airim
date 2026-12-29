package user

import (
	"bytes"
	"crypto/rand"
	"encoding/base64"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

func TestEndpointLifecycle(t *testing.T) {
	dbtest.Isolate(t)
	ctx := t.Context()
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	if err = migrate(ctx, orm); err != nil {
		t.Fatal(err)
	}
	key := make([]byte, 32)
	rand.Read(key)
	path := filepath.Join(t.TempDir(), "key")
	if err = os.WriteFile(path, []byte(base64.StdEncoding.EncodeToString(key)), 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("AIRIM_PUSH_KEY_FILE", path)
	t.Setenv("AIRIM_FCM_PROJECT_ID", "airim-test")
	now := time.Now()
	s := &Server{orm: orm, now: func() time.Time { return now }}
	for i, device := range []string{"phone", "tablet"} {
		err = orm.Transact(ctx, false, func(tx *db.Tx) error {
			return insertBoundSession(ctx, tx, &model.Session{UserId: int64(i + 1), TokenHash: hashSessionToken(device), ExpiresAt: now.Add(time.Hour).Unix()}, device)
		})
		if err != nil {
			t.Fatal(err)
		}
	}
	caller := rpc.WithHeaders(ctx, rpc.Headers{FromService: "message"})
	sender := rpc.WithHeaders(ctx, rpc.Headers{FromService: "syspush"})
	reg := &pb.RegisterPushEndpointRequest{SessionToken: "phone", Platform: "android", AppId: "airim-test", Permission: true, InstallationId: "unit-test-installation"}
	register := func() string {
		t.Helper()
		got, err := s.RegisterPushEndpoint(ctx, reg)
		if err != nil || got.GetBindingRef() == "" {
			t.Fatal("register", err)
		}
		return got.BindingRef
	}
	local := register()
	reg.Fid = strings.Repeat("a", 22)
	first := register()
	if first == local || first != register() {
		t.Fatal("unexpected binding generation")
	}
	row, err := db.First[model.PushEndpoint](ctx, orm, equals("device_id", "phone"))
	if err != nil || row == nil || len(row.EncryptedFid) == 0 || bytes.Contains(row.EncryptedFid, []byte(reg.Fid)) {
		t.Fatal("FID storage", err)
	}
	req := &pb.PushBindingRequest{BindingRef: first}
	if _, err = s.ResolvePushEndpoint(caller, req); err == nil {
		t.Fatal("message resolved a credential")
	}
	target, err := s.ResolvePushEndpoint(sender, req)
	if err != nil || target.GetFid() != reg.Fid {
		t.Fatal("resolve", err)
	}
	query := &pb.PushTargetsRequest{Candidates: []*pb.PushCandidate{
		{UserId: 1, DeviceId: "phone", PeerId: 2, CreatedAtMs: now.UnixMilli()},
		{UserId: 1, DeviceId: "phone", PeerId: 2, CreatedAtMs: now.UnixMilli() - 1},
		{UserId: 2, DeviceId: "phone"}, {UserId: 2, DeviceId: "tablet"},
	}}
	policy, err := s.BatchPushTargets(caller, query)
	if err != nil || len(policy.GetTargets()) != 4 {
		t.Fatal(err)
	}
	if policy.Targets[0].BindingRef != first || policy.Targets[1].BindingRef != "" || policy.Targets[2].Active || !policy.Targets[3].Active || policy.Targets[3].Permission != nil {
		t.Fatal("bad push policy")
	}
	if _, err = orm.Raw(ctx, "INSERT INTO user_conversation_preferences(record_key,user_id,peer_id,pinned,muted,hidden,blocked) VALUES ('1:2',1,2,false,true,false,false)"); err != nil {
		t.Fatal(err)
	}
	policy, err = s.BatchPushTargets(caller, query)
	if err != nil || policy.Targets[0].BindingRef != "" {
		t.Fatal("muted", err)
	}
	reg.SessionToken = "tablet"
	second := register()
	if second == first {
		t.Fatal("reused generation after account change")
	}
	if old, err := s.ResolvePushEndpoint(sender, req); err != nil || old.GetFid() != "" {
		t.Fatal("old account still reachable", err)
	}
	if _, err = s.InvalidatePushEndpoint(sender, req); err != nil {
		t.Fatal(err)
	}
	req.BindingRef = second
	if got, err := s.ResolvePushEndpoint(sender, req); err != nil || got.GetFid() != reg.Fid {
		t.Fatal("stale invalidation", err)
	}
	reg.Fid = ""
	reg.Permission = false
	register()
	if old, err := s.ResolvePushEndpoint(sender, req); err != nil || old.GetFid() != "" {
		t.Fatal("revoked permission still reachable", err)
	}
}
