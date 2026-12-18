//go:build integration

package core_test

import (
	"bytes"
	"context"
	"encoding/hex"
	"errors"
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/client/core"
	"github.com/nyan233/airim/client/internal/binding"
	"github.com/nyan233/airim/client/internal/statefile"
	clientpb "github.com/nyan233/airim/client/pb"
	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	keypb "github.com/nyan233/airim/service/key/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
	"google.golang.org/protobuf/types/known/emptypb"
)

func invitationCodes(t *testing.T, count int) []string {
	t.Helper()
	codes := strings.Split(os.Getenv("AIRIM_TEST_INVITATION_CODES"), ",")
	if len(codes) < count {
		t.Fatalf("set AIRIM_TEST_INVITATION_CODES to at least %d fresh comma-separated invitation codes", count)
	}
	seen := make(map[string]bool, len(codes))
	for i, code := range codes {
		code = strings.ToLower(strings.TrimSpace(code))
		if _, err := hex.DecodeString(code); len(code) != 16 || err != nil {
			t.Fatalf("AIRIM_TEST_INVITATION_CODES entry %d must contain 16 hexadecimal characters", i+1)
		}
		if seen[code] {
			t.Fatalf("AIRIM_TEST_INVITATION_CODES entry %d must be unique", i+1)
		}
		seen[code], codes[i] = true, code
	}
	return codes
}

// TestComposeClient exercises the public SDK with two independent devices.
func TestComposeClient(t *testing.T) {
	codes := invitationCodes(t, 2)
	gateway, err := core.NewGateway(os.Getenv("AIRIM_TEST_GATEWAY_URL"))
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 75*time.Second)
	defer cancel()
	open := func(path string) *core.Runtime {
		t.Helper()
		opts, err := statefile.Open(path)
		if err != nil {
			t.Fatal(err)
		}
		runtime, err := core.NewRuntime(gateway, opts)
		if err != nil {
			t.Fatal(err)
		}
		runtime.Start(ctx)
		t.Cleanup(func() { runtime.Close() })
		return runtime
	}
	register := func(runtime *core.Runtime, name, invitationCode string) {
		t.Helper()
		account := fmt.Sprintf("sdk_%s_%x", name, time.Now().UnixNano())
		if err := runtime.Register(ctx, account, "integration-password", name, invitationCode); err != nil {
			t.Fatal(err)
		}
	}
	call := func(route string, req proto.Message) proto.Message {
		t.Helper()
		out, err := gateway.Invoke(ctx, req, route)
		if err != nil {
			t.Fatalf("%s: %v", route, err)
		}
		return out
	}
	waitFor := func(runtime *core.Runtime, description string, ready func(*clientpb.RuntimeEvent) bool) {
		t.Helper()
		timer := time.NewTimer(20 * time.Second)
		defer timer.Stop()
		var lastError string
		for {
			select {
			case event, ok := <-runtime.Events():
				if !ok {
					t.Fatal("runtime closed while waiting for", description)
				}
				if event.Kind == clientpb.EventKind_ERROR {
					lastError = event.Detail
				}
				if ready(event) {
					return
				}
			case <-timer.C:
				t.Fatalf("timeout waiting for %s (last runtime error %q)", description, lastError)
			}
		}
	}
	dir := t.TempDir()
	bobPath := filepath.Join(dir, "bob.pb")
	alice, bob := open(filepath.Join(dir, "alice.pb")), open(bobPath)
	register(alice, "alice", codes[0])
	register(bob, "bob", codes[1])
	a, b := alice.Snapshot().Session, bob.Snapshot().Session
	applied := call("contact/Apply", &contactpb.ApplyRequest{SessionToken: a.SessionToken, ContactId: b.Profile.Id, RequestId: "compose-contact"}).(*contactpb.ContactResponse)
	call("contact/Respond", &contactpb.RespondRequest{SessionToken: b.SessionToken, PeerId: a.Profile.Id,
		ApplicationVersion: applied.Contact.ApplicationVersion, Accept: true})
	publish := func(session *userpb.AuthResponse) (*clientpb.DeviceKeys, *keypb.Bundle) {
		t.Helper()
		keys, err := core.GenerateDeviceKeys()
		if err != nil {
			t.Fatal(err)
		}
		request, err := core.BuildPublishRequest(&clientpb.BuildPublishRequest{
			Keys: keys, UserId: session.Profile.Id, DeviceId: session.DeviceId, SessionToken: session.SessionToken,
		})
		if err != nil {
			t.Fatal(err)
		}
		return keys, call("key/Publish", request).(*keypb.BundleResponse).Bundle
	}
	aKeys, aBundle := publish(a)
	bKeys, bBundle := publish(b)
	exchange := func(session *userpb.AuthResponse, keys *clientpb.DeviceKeys, trustedPeer *keypb.Bundle) []byte {
		t.Helper()
		peers := call("key/List", &keypb.ListRequest{SessionToken: session.SessionToken, UserId: trustedPeer.UserId}).(*keypb.ListResponse)
		if len(peers.Bundles) != 1 {
			t.Fatalf("expected one peer device, got %d", len(peers.Bundles))
		}
		result, err := core.Exchange(&clientpb.ExchangeRequest{Keys: keys, UserId: session.Profile.Id, DeviceId: session.DeviceId,
			Peer: &clientpb.VerifyBundleRequest{UserId: trustedPeer.UserId, DeviceId: trustedPeer.DeviceId, PinnedFingerprint: trustedPeer.Fingerprint, Bundle: peers.Bundles[0]}})
		if err != nil {
			t.Fatal(err)
		}
		return result.SessionKey
	}
	aKey, bKey := exchange(a, aKeys, bBundle), exchange(b, bKeys, aBundle)
	if len(aKey) != 32 || !bytes.Equal(aKey, bKey) {
		t.Fatal("peers derived different session keys")
	}
	waitFor(bob, "MQTT subscription", func(e *clientpb.RuntimeEvent) bool { return e.Kind == clientpb.EventKind_CONNECTED })
	assertMessages := func(runtime *core.Runtime, peer int64, group string, want ...string) bool {
		t.Helper()
		for _, conv := range runtime.Snapshot().Conversations {
			if conv.PeerId != peer || conv.GroupId != group || len(conv.Messages) != len(want) {
				continue
			}
			for i, m := range conv.Messages {
				if m.GetContent().GetText().GetText() != want[i] || m.MsgId == 0 {
					return false
				}
			}
			return true
		}
		return false
	}
	if err := alice.Send(ctx, b.Profile.Id, "online"); err != nil {
		t.Fatal(err)
	}
	waitFor(bob, "incoming private message", func(e *clientpb.RuntimeEvent) bool {
		return assertMessages(bob, a.Profile.Id, "", "online")
	})
	group := call("group/Create", &grouppb.CreateRequest{SessionToken: a.SessionToken, Name: "SDK room", RequestId: "sdk-room"}).(*grouppb.GroupResponse).Group.GroupId
	call("group/AddMember", &grouppb.MemberRequest{SessionToken: a.SessionToken, GroupId: group, UserId: b.Profile.Id})
	if err := alice.SendGroup(ctx, group, "in group"); err != nil {
		t.Fatal(err)
	}
	waitFor(bob, "incoming group message", func(e *clientpb.RuntimeEvent) bool { return assertMessages(bob, 0, group, "in group") })
	if err := bob.Close(); err != nil {
		t.Fatal(err)
	}
	if err := alice.Send(ctx, b.Profile.Id, "offline"); err != nil {
		t.Fatal(err)
	}
	resumed := open(bobPath)
	waitFor(resumed, "offline catch-up", func(e *clientpb.RuntimeEvent) bool {
		return assertMessages(resumed, a.Profile.Id, "", "online", "offline")
	})
	if err := resumed.Sync(ctx); err != nil {
		t.Fatal(err)
	}
	if !assertMessages(resumed, a.Profile.Id, "", "online", "offline") {
		t.Fatal("repeated sync changed private history")
	}
	history := call("message/History", &messagepb.HistoryRequest{SessionToken: b.SessionToken, PeerId: a.Profile.Id, Limit: 10}).(*messagepb.PageResponse)
	if len(history.Messages) != 2 {
		t.Fatalf("got %d messages in server history", len(history.Messages))
	}
}

// TestComposeClientBinding exercises the same binary API used by Flutter and Web.
func TestComposeClientBinding(t *testing.T) {
	codes := invitationCodes(t, 3)
	path := filepath.Join(t.TempDir(), "state.pb")
	open := func() *binding.Client {
		t.Helper()
		opts, err := statefile.Open(path)
		if err != nil {
			t.Fatal(err)
		}
		c, err := binding.Open(os.Getenv("AIRIM_TEST_GATEWAY_URL"), opts)
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() { c.Close() })
		return c
	}
	c := open()
	call := func(route string, input, output proto.Message) {
		t.Helper()
		payload, err := anypb.New(input)
		if err != nil {
			t.Fatal(err)
		}
		wire, err := proto.Marshal(&clientpb.InvokeRequest{Route: route, Request: payload})
		if err != nil {
			t.Fatal(err)
		}
		result, err := c.Call(wire)
		if err != nil {
			t.Fatalf("%s: %v", route, err)
		}
		response := new(clientpb.InvokeResponse)
		if err := proto.Unmarshal(result, response); err != nil {
			t.Fatal(err)
		}
		if status := response.GetError(); status != nil {
			t.Fatalf("%s: %s (%d): %s", route, status.Source, status.Code, status.Message)
		}
		if err := response.GetResponse().UnmarshalTo(output); err != nil {
			t.Fatalf("%s: %v", route, err)
		}
	}
	account := fmt.Sprintf("abi_%x", time.Now().UnixNano())
	call("runtime/Register", &clientpb.RuntimeCredentials{
		Account: account, Password: "abi-test-password", InvitationCode: codes[2],
	}, &emptypb.Empty{})
	snapshot := new(clientpb.RuntimeState)
	call("runtime/Snapshot", &emptypb.Empty{}, snapshot)
	original, rotated := snapshot.GetSession(), new(userpb.AuthResponse)
	gateway, err := core.NewGateway(os.Getenv("AIRIM_TEST_GATEWAY_URL"))
	if err != nil {
		t.Fatal(err)
	}
	requireRevoked := func(token string) {
		t.Helper()
		_, err := gateway.Invoke(context.Background(), &userpb.GetMyProfileRequest{SessionToken: token}, "user/GetMyProfile")
		var httpErr *core.HTTPError
		var gatewayErr *core.GatewayError
		if !errors.As(err, &httpErr) || httpErr.Status != http.StatusUnauthorized ||
			!errors.As(err, &gatewayErr) || gatewayErr.Code != gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED {
			t.Fatalf("expected gateway rejection of revoked session, got %v", err)
		}
	}
	call("user/RefreshSession", &userpb.RefreshSessionRequest{}, rotated)
	if original.SessionToken == rotated.SessionToken || original.DeviceKey == "" || original.DeviceKey != rotated.DeviceKey {
		t.Fatal("expected token rotation on the original device")
	}
	requireRevoked(original.SessionToken)
	if err := c.Close(); err != nil {
		t.Fatal(err)
	}
	c = open()
	profile := new(userpb.MyProfileResponse)
	call("user/GetMyProfile", &userpb.GetMyProfileRequest{}, profile)
	if profile.Account != account {
		t.Fatal("reopened session does not match the registered account")
	}
	call("user/Logout", &userpb.LogoutRequest{}, new(userpb.LogoutResponse))
	requireRevoked(rotated.SessionToken)
	state := new(clientpb.RuntimeState)
	call("runtime/Snapshot", &emptypb.Empty{}, state)
	if state.Session != nil || state.OwnerId != 0 {
		t.Fatal("signed-out snapshot still contains the prior identity")
	}
}
