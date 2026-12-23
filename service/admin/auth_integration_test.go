package admin

import (
	"crypto/rand"
	"errors"
	"os"
	"strconv"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rawhttp"
	"github.com/nyan233/airim/service/admin/client/pb"
)

func TestAdminSessionRequiresCurrentRecord(t *testing.T) {
	addr := os.Getenv("AIRIM_SESSION_TEST_VALKEY_ADDR")
	if addr == "" {
		t.Skip("requires an isolated Valkey")
	}
	dbtest.Isolate(t)
	t.Setenv("AIRIM_SESSION_VALKEY_ADDR", addr)
	t.Setenv("AIRIM_SESSION_VALKEY_PASSWORD", os.Getenv("AIRIM_SESSION_TEST_VALKEY_PASSWORD"))
	password := rand.Text()
	t.Setenv("AIRIM_ADMIN_BOOTSTRAP_PASSWORD", password)
	ctx := t.Context()
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(s.Close)
	issued := time.Now()
	login, err := s.Login(ctx, &pb.LoginRequest{Account: rootAccount, Password: password})
	if err != nil {
		t.Fatal(err)
	}
	if login.ExpiresAt < issued.Add(24*time.Hour).Unix() || login.ExpiresAt > time.Now().Add(24*time.Hour).Unix() {
		t.Fatal("login did not issue a 24-hour session")
	}
	req := &pb.SessionRequest{SessionToken: login.SessionToken}
	if _, err := s.Me(ctx, req); err != nil {
		t.Fatal(err)
	}
	gateway := rpc.WithHeaders(ctx, rpc.Headers{FromService: "gateway"})
	id := login.Account.Id
	actor := rpc.Identity{Type: "admin", Key: strconv.FormatInt(id, 10), RBACKey: subjectKey(id),
		AccountVersion: 1, SessionHash: tokenHash(login.SessionToken)}
	signed := rpc.WithIdentity(gateway, actor)
	if _, err := s.Me(signed, &pb.SessionRequest{}); err != nil {
		t.Fatal(err)
	}
	expectDenied := func(actor rpc.Identity) {
		t.Helper()
		_, err := s.Me(rpc.WithIdentity(gateway, actor), req)
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || remote.Source != ServiceName || remote.Code != int32(pb.ErrorCode_ADMIN_UNAUTHENTICATED) {
			t.Fatalf("expected administrator authentication error, got %v", err)
		}
	}
	missing := actor
	missing.SessionHash = ""
	expectDenied(missing)
	noncanonical := actor
	noncanonical.Key = "0" + actor.Key
	expectDenied(noncanonical)
	stale := actor
	stale.AccountVersion++
	expectDenied(stale)
	other := actor
	other.Key = strconv.FormatInt(id+1, 10)
	other.RBACKey = subjectKey(id + 1)
	expectDenied(other)
	if _, err := s.Logout(rpc.WithIdentity(gateway, other), req); err == nil {
		t.Fatal("accepted logout for another administrator's session")
	}
	if _, err := s.Me(signed, &pb.SessionRequest{}); err != nil {
		t.Fatalf("owner session changed after rejected logout: %v", err)
	}
	if _, err := s.Logout(signed, &pb.SessionRequest{}); err != nil {
		t.Fatal(err)
	}
	expectDenied(actor)
	fresh, err := s.Login(ctx, &pb.LoginRequest{Account: rootAccount, Password: password})
	if err != nil {
		t.Fatal(err)
	}
	issued = time.Now()
	rotated, err := s.ChangePassword(ctx, &pb.ChangePasswordRequest{SessionToken: fresh.SessionToken, CurrentPassword: password, NewPassword: rand.Text()})
	if err != nil || rotated.GetExpiresAt() < issued.Add(24*time.Hour).Unix() || rotated.GetExpiresAt() > time.Now().Add(24*time.Hour).Unix() {
		t.Fatalf("rotation: %v", err)
	}
	actor.AccountVersion++
	actor.SessionHash = tokenHash(rotated.SessionToken)
	authCtx := rpc.WithIdentity(gateway, actor)
	access, err := s.GrafanaAuth(authCtx, &rawhttp.RawReq{})
	if err != nil || access.GetHttpCode() != 204 || len(access.Headers) != 2 || access.Headers[1].Value != "Admin" {
		t.Fatalf("auth proxy: %v", err)
	}
	if _, err = s.Logout(authCtx, &pb.SessionRequest{}); err != nil {
		t.Fatal(err)
	}
	access, err = s.GrafanaAuth(authCtx, &rawhttp.RawReq{})
	if err != nil || access.GetHttpCode() != 401 || len(access.Headers) != 0 {
		t.Fatal("monitor session survived logout")
	}
}
