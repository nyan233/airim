//go:build integration

package core_test

import (
	"bytes"
	"context"
	"fmt"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/nyan233/airim/client/core"
	"github.com/nyan233/airim/client/internal/binding"
	clientpb "github.com/nyan233/airim/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	keypb "github.com/nyan233/airim/service/key/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
	"google.golang.org/protobuf/types/known/emptypb"
)

// TestComposeClient exercises the public SDK with two independent devices.
func TestComposeClient(t *testing.T) {
	gateway, err := core.NewGateway(os.Getenv("AIRIM_TEST_GATEWAY_URL"))
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 75*time.Second)
	defer cancel()
	open := func(path string) *core.Runtime {
		t.Helper()
		runtime, err := core.NewRuntime(gateway, core.NewFileStore(path))
		if err != nil {
			t.Fatal(err)
		}
		runtime.Start(ctx)
		t.Cleanup(func() { runtime.Close() })
		return runtime
	}
	register := func(runtime *core.Runtime, name string) {
		t.Helper()
		account := fmt.Sprintf("sdk_%s_%x", name, time.Now().UnixNano())
		if err := runtime.Register(ctx, account, "integration-password", name); err != nil {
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
	register(alice, "alice")
	register(bob, "bob")
	a, b := alice.Snapshot().Session, bob.Snapshot().Session
	applied := call("contact/Apply", &contactpb.PeerRequest{SessionToken: a.SessionToken, PeerId: b.Profile.Id}).(*contactpb.ContactResponse)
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
	path := filepath.Join(t.TempDir(), "state.pb")
	open := func() *binding.Client {
		t.Helper()
		c, err := binding.Open(os.Getenv("AIRIM_TEST_GATEWAY_URL"), core.NewFileStore(path))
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
	original, rotated := new(userpb.AuthResponse), new(userpb.AuthResponse)
	call("user/Register", &userpb.RegisterRequest{Account: account, Password: "abi-test-password"}, original)
	call("user/RefreshSession", &userpb.RefreshSessionRequest{}, rotated)
	if original.SessionToken == rotated.SessionToken || original.DeviceKey == "" || original.DeviceKey != rotated.DeviceKey {
		t.Fatal("expected token rotation on the original device")
	}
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
	state := new(clientpb.RuntimeState)
	call("runtime/Snapshot", &emptypb.Empty{}, state)
	if state.Session != nil || state.OwnerId != 0 {
		t.Fatal("signed-out snapshot still contains the prior identity")
	}
}
