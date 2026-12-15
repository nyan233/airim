package core

import (
	"context"
	"errors"
	"io"
	"testing"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestApplyRestoresUnknownOutcome(t *testing.T) {
	store := NewMemoryStore()
	ctx := t.Context()
	var first string
	invoke := func(_ context.Context, req proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			return testSession(), nil
		case "contact/Apply":
			v := req.(*contactpb.ApplyRequest)
			if v.ContactId != 42 || v.RequestId == "" || v.SessionToken != "session" {
				t.Fatal("invalid application")
			}
			if first == "" {
				first = v.RequestId
				return nil, io.ErrUnexpectedEOF
			}
			if first != v.RequestId {
				t.Fatal("new request ID after timeout")
			}
			return &contactpb.ContactResponse{Contact: &contactpb.Contact{PeerId: 42}}, nil
		}
		t.Fatal(route)
		return nil, nil
	}
	r := testRuntime(t, store, invoke)
	if err := r.Login(ctx, "a", "b"); err != nil {
		t.Fatal(err)
	}
	if _, err := r.ApplyContact(ctx, 100, 42); !errors.Is(err, io.ErrUnexpectedEOF) {
		t.Fatal(err)
	}
	r.Close()
	r = testRuntime(t, store, invoke)
	if _, err := r.ApplyContact(ctx, 101, 42); !errors.Is(err, ErrNoSession) {
		t.Fatal("wrong account applied")
	}
	if _, err := r.ApplyContact(ctx, 100, 42); err != nil || len(r.Snapshot().PendingApplications) != 0 {
		t.Fatal("retry failed", err)
	}
}

func TestGreetingReconciliation(t *testing.T) {
	store := NewMemoryStore()
	ctx := t.Context()
	active := &contactpb.Contact{PeerId: 42, RequestedBy: 100, ApplicationVersion: 3, AcceptedAtMs: 500, State: contactpb.State_STATE_ACCEPTED, CanGreet: true}
	reads := 0
	invoke := func(_ context.Context, req proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			auth := testSession()
			if req.(*userpb.LoginRequest).Account == "other" {
				auth.Profile.Id = 101
				auth.SessionToken = "other"
			}
			return auth, nil
		case "contact/List":
			reads++
			if req.(*contactpb.ListRequest).State == contactpb.State_STATE_PENDING {
				return &contactpb.ListResponse{}, nil
			}
			return &contactpb.ListResponse{Contacts: []*contactpb.Contact{proto.Clone(active).(*contactpb.Contact)}}, nil
		case "user/GetConversationPreferences":
			return &userpb.PreferencesResponse{}, nil
		case "user/GetProfile":
			return &userpb.ProfileResponse{Profile: &userpb.Profile{Id: 42, Name: "Alex"}}, nil
		}
		t.Fatal(route)
		return nil, nil
	}
	must := func(err error) {
		t.Helper()
		if err != nil {
			t.Fatal(err)
		}
	}
	r := testRuntime(t, store, invoke)
	must(r.Login(ctx, "owner", "test"))
	expect := func(n int) {
		t.Helper()
		if len(r.Snapshot().Greetings) != n {
			t.Fatalf("expected %d greetings", n)
		}
	}
	notify := func(id string, v int64) error {
		body, err := proto.Marshal(&contactpb.ContactAcceptedHint{PeerId: 42, ApplicationVersion: v, AcceptedAtMs: 500})
		must(err)
		data, err := proto.Marshal(&mqttpb.Notification{EventId: id, EventType: "contact.accepted", SchemaVersion: 1, Payload: body})
		must(err)
		_, err = r.handleNotification(ctx, "session", data)
		return err
	}
	must(notify("stale", 2))
	expect(0)
	must(r.RefreshContacts(ctx))
	expect(1)
	must(notify("accepted", 3))
	expect(1)
	before := reads
	must(notify("accepted", 3))
	if reads != before || len(r.Snapshot().Conversations) != 0 {
		t.Fatal("duplicate event or synthetic chat")
	}
	active.CanGreet = false
	must(r.RefreshContacts(ctx))
	expect(0)
	active.CanGreet = true
	must(r.RefreshContacts(ctx))
	expect(1)
	must(r.OpenPrivateChat(ctx, 42))
	expect(0)
	r.Close()
	r = testRuntime(t, store, invoke)
	must(r.RefreshContacts(ctx))
	expect(0)
	must(r.Login(ctx, "other", "test"))
	if !errors.Is(notify("late", 3), context.Canceled) || len(r.Snapshot().DismissedGreetings) != 0 {
		t.Fatal("cross-account contact state")
	}
	must(r.Login(ctx, "owner", "test"))
	must(r.RefreshContacts(ctx))
	expect(0)
	active.ApplicationVersion++
	must(notify("next", 4))
	expect(1)
	state := r.cloneState()
	state.Conversations = []*clientpb.ConversationState{{PeerId: 42, Messages: []*messagepb.Entry{{SentAtMs: 501}}}}
	must(r.commit(state))
	expect(0)
	must(r.RefreshContacts(ctx))
	expect(0)
}

func TestLegacyQRSessionChecksIssuerBeforeResolving(t *testing.T) {
	now := time.Now().Unix()
	code := &userpb.ContactQRCode{Version: 1, Purpose: "airim.contact", UserId: 42, Issuer: "other", GeneratedAt: now, ExpiresAt: now + 300, Proof: make([]byte, 32)}
	issued, resolved := 0, 0
	r := testRuntime(t, NewMemoryStore(), func(_ context.Context, req proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			auth := testSession()
			auth.ContactIssuer = ""
			return auth, nil
		case "user/IssueContactQR":
			issued++
			in := req.(*userpb.IssueContactQRRequest)
			if in.Refresh || in.SessionToken != "session" {
				t.Fatal("unsafe issuer lookup")
			}
			return &userpb.ContactQRResponse{Code: &userpb.ContactQRCode{UserId: 100, Issuer: "local"}}, nil
		case "user/ResolveContactQR":
			resolved++
			return &userpb.ProfileResponse{Profile: &userpb.Profile{Id: 42}}, nil
		}
		t.Fatal(route)
		return nil, nil
	})
	defer r.Close()
	if err := r.Login(t.Context(), "a", "b"); err != nil {
		t.Fatal(err)
	}
	scan := func() error {
		raw, err := proto.Marshal(code)
		if err != nil {
			t.Fatal(err)
		}
		_, err = r.ResolveContactQR(t.Context(), raw)
		return err
	}
	if err := scan(); err == nil || resolved != 0 {
		t.Fatal("foreign code reached server")
	}
	code.Issuer = "local"
	if err := scan(); err != nil {
		t.Fatal(err)
	}
	if issued != 1 || resolved != 1 || r.Snapshot().Session.ContactIssuer != "local" {
		t.Fatal("issuer not cached")
	}
}
