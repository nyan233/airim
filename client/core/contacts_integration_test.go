//go:build integration

package core_test

import (
	"bytes"
	"errors"
	"fmt"
	"os"
	"testing"
	"time"

	"github.com/nyan233/airim/client/core"
	clientpb "github.com/nyan233/airim/client/pb"
	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestContactJourney(t *testing.T) {
	ctx := t.Context()
	must := func(err error) {
		t.Helper()
		if err != nil {
			t.Fatal(err)
		}
	}
	g, err := core.NewGateway(os.Getenv("AIRIM_TEST_GATEWAY_URL"))
	must(err)
	codes := invitationCodes(t, 3)
	name := fmt.Sprintf("%d", time.Now().UnixNano())
	open := func(i int, n string) *core.Runtime {
		r, err := core.NewRuntime(g, nil)
		must(err)
		t.Cleanup(func() { r.Close() })
		must(r.Register(ctx, fmt.Sprintf("ct_%s_%d", name, i), "test-contact-password", n, codes[i]))
		return r
	}
	a, b, c := open(0, "甲"), open(1, name), open(2, name)
	x, y, z := a.Snapshot().OwnerId, b.Snapshot().OwnerId, c.Snapshot().OwnerId
	call := func(r *core.Runtime, route string, req proto.Message) proto.Message {
		t.Helper()
		res, err := r.Invoke(ctx, req, route)
		must(err)
		return res
	}
	search := func(cursor string) *userpb.SearchProfilesResponse {
		return call(a, "user/SearchProfiles", &userpb.SearchProfilesRequest{Name: " " + name + " ", Limit: 1, Cursor: cursor}).(*userpb.SearchProfilesResponse)
	}
	first := search("")
	if len(first.Profiles) != 1 || first.Profiles[0].Id != y || first.NextCursor == "" {
		t.Fatal(first)
	}
	second := search(first.NextCursor)
	if len(second.Profiles) != 1 || second.Profiles[0].Id != z || second.NextCursor != "" {
		t.Fatal(second)
	}
	_, err = a.SearchProfiles(ctx, "other", first.NextCursor)
	var ue *core.UserError
	if !errors.As(err, &ue) || ue.Code != userpb.ErrorCode_USER_INVALID_ARGUMENT {
		t.Fatalf("unbound cursor: %v", err)
	}
	qr, err := b.ContactQR(ctx, false)
	must(err)
	same, err := b.ContactQR(ctx, false)
	must(err)
	if !bytes.Equal(qr, same) {
		t.Fatal("redisplay rotated QR")
	}
	p, err := a.ResolveContactQR(ctx, qr)
	must(err)
	if p.Id != y {
		t.Fatal(p.Id)
	}
	code := &userpb.ContactQRCode{}
	must(proto.Unmarshal(qr, code))
	for _, change := range []func(*userpb.ContactQRCode){
		func(v *userpb.ContactQRCode) { v.UserId = z }, func(v *userpb.ContactQRCode) { v.ExpiresAt++ },
		func(v *userpb.ContactQRCode) { v.Purpose = "airim.e2ee" }, func(v *userpb.ContactQRCode) { v.Issuer = "another" },
		func(v *userpb.ContactQRCode) { v.Proof[0] ^= 1 },
	} {
		v := proto.Clone(code).(*userpb.ContactQRCode)
		change(v)
		data, err := proto.Marshal(v)
		must(err)
		if _, err = a.ResolveContactQR(ctx, data); err == nil {
			t.Fatal("tampered QR accepted")
		}
	}
	_, err = b.ContactQR(ctx, true)
	must(err)
	if _, err = a.ResolveContactQR(ctx, qr); err == nil {
		t.Fatal("old QR still active")
	}
	_, relation, err := a.ContactProfile(ctx, x, y)
	must(err)
	if relation.State != contactpb.State_STATE_UNSPECIFIED {
		t.Fatal("preview changed relationship")
	}
	_, err = g.Invoke(ctx, &contactpb.ApplyRequest{SessionToken: "bad", ContactId: y, RequestId: "invalid"}, "contact/Apply")
	var ge *core.GatewayError
	if !errors.As(err, &ge) || ge.Code != gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED || ge.Source != "gateway" {
		t.Fatalf("lost gateway authentication error: %v", err)
	}
	wait := func(match func(*clientpb.RuntimeEvent) bool) {
		timer := time.NewTimer(12 * time.Second)
		defer timer.Stop()
		for {
			select {
			case e := <-a.Events():
				if e.Kind == clientpb.EventKind_ERROR {
					t.Fatal(e.Detail)
				}
				if match(e) {
					return
				}
			case <-timer.C:
				t.Fatal("missing realtime event")
			}
		}
	}
	a.Start(ctx)
	wait(func(e *clientpb.RuntimeEvent) bool { return e.Kind == clientpb.EventKind_CONNECTED })
	establish := func(receiver *core.Runtime, peer int64) {
		req, err := a.ApplyContact(ctx, x, peer)
		must(err)
		call(receiver, "contact/Respond", &contactpb.RespondRequest{PeerId: x, ApplicationVersion: req.ApplicationVersion, Accept: true})
	}
	establish(b, y)
	wait(func(e *clientpb.RuntimeEvent) bool { return e.GetNotification().GetEventType() == "contact.accepted" })
	if s := a.Snapshot(); len(s.Greetings) != 1 || s.Greetings[0].PeerId != y || len(s.Conversations) != 0 {
		t.Fatal("greeting missing or created a conversation")
	}
	must(a.OpenPrivateChat(ctx, y))
	must(a.RefreshContacts(ctx))
	if len(a.Snapshot().Greetings) != 0 {
		t.Fatal("dismissed greeting reappeared")
	}
	invalidCard := &messagepb.SendRequest{PeerId: y, ClientMsgId: "not-friends", Kind: messagepb.Kind_KIND_CONTACT_CARD,
		Content: &messagepb.MessageContent{Body: &messagepb.MessageContent_ContactCard{ContactCard: &messagepb.ContactCardContent{ContactId: z}}}}
	_, err = a.SendMessage(ctx, invalidCard)
	var me *core.MessageError
	if !errors.As(err, &me) || me.Code != messagepb.ErrorCode_MESSAGE_FORBIDDEN {
		t.Fatalf("non-contact card: %v", err)
	}
	establish(c, z)
	call(b, "user/UpdateProfile", &userpb.UpdateProfileRequest{Signature: proto.String("first")})
	card := &messagepb.SendRequest{PeerId: z, ClientMsgId: "card", Kind: messagepb.Kind_KIND_CONTACT_CARD, Content: &messagepb.MessageContent{Body: &messagepb.MessageContent_ContactCard{ContactCard: &messagepb.ContactCardContent{ContactId: y, UserName: "spoofed"}}}}
	sent, err := a.SendMessage(ctx, card)
	must(err)
	if snap := sent.Content.GetContactCard(); snap.GetUserName() != name || snap.GetUserSign() != "first" {
		t.Fatal("invalid snapshot", snap)
	}
	call(b, "user/UpdateProfile", &userpb.UpdateProfileRequest{Name: proto.String("new name"), Signature: proto.String("")})
	retry, err := a.SendMessage(ctx, card)
	must(err)
	if !proto.Equal(sent, retry) {
		t.Fatal("card retry did not reuse snapshot")
	}
	p, _, err = c.ContactProfile(ctx, z, y)
	must(err)
	if p.Name != "new name" || p.Signature != "" {
		t.Fatal("stale profile")
	}
	req, err := c.ApplyContact(ctx, z, y)
	must(err)
	_, err = a.RevokeMessage(ctx, &messagepb.MessageRequest{PeerId: z, MsgId: sent.MsgId})
	must(err)
	history := call(c, "message/History", &messagepb.HistoryRequest{PeerId: x}).(*messagepb.PageResponse)
	if len(history.Messages) != 1 || history.Messages[0].Content != nil || history.Messages[0].RevokedAtMs == 0 {
		t.Fatal("revoked card still visible")
	}
	call(b, "contact/Respond", &contactpb.RespondRequest{PeerId: z, ApplicationVersion: req.ApplicationVersion, Accept: true})
	c.Start(ctx)
	timeout := time.NewTimer(10 * time.Second)
	defer timeout.Stop()
	for len(c.Snapshot().Greetings) == 0 {
		select {
		case e := <-c.Events():
			if e.Kind == clientpb.EventKind_ERROR {
				t.Fatal(e.Detail)
			}
		case <-timeout.C:
			t.Fatal("no greeting after offline recovery")
		}
	}
	if len(c.Snapshot().Greetings) != 1 {
		t.Fatal("offline greeting missing")
	}
	call(b, "user/SetConversationPreferences", &userpb.SetConversationPreferencesRequest{PeerId: z, Blocked: proto.Bool(true)})
	must(c.RefreshContacts(ctx))
	if len(c.Snapshot().Greetings) != 0 {
		t.Fatal("blocked greeting still visible")
	}
	results, err := c.SearchProfiles(ctx, "new name", "")
	must(err)
	for _, row := range results.Profiles {
		if row.Id == y {
			t.Fatal("blocked name leaked")
		}
	}
	_, err = c.ApplyContact(ctx, z, y)
	var ce *core.ContactError
	if !errors.As(err, &ce) || ce.Code != contactpb.ErrorCode_CONTACT_FORBIDDEN {
		t.Fatal("blocked application", err)
	}
}
