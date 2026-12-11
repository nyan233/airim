package core

import (
	"context"
	"errors"
	"io"
	"path/filepath"
	"testing"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

type testInvoker func(context.Context, proto.Message, string) (proto.Message, error)

func (fn testInvoker) Invoke(ctx context.Context, request proto.Message, route string) (proto.Message, error) {
	return fn(ctx, request, route)
}

func testSession() *userpb.AuthResponse {
	return &userpb.AuthResponse{
		SessionToken: "session", Profile: &userpb.Profile{Id: 100}, ExpiresAt: time.Now().Add(time.Hour).Unix(),
		DeviceId: "test", DeviceKey: "test", MqttUrl: "ws://example.invalid/mqtt", MqttTopic: "test",
	}
}

func testRuntime(t *testing.T, store Store, invoke testInvoker) *Runtime {
	t.Helper()
	r, err := newRuntime(invoke, store, "https://example.invalid")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { r.Close() })
	return r
}

func TestPendingMessageReplayedAfterRestart(t *testing.T) {
	ctx := t.Context()
	store := NewFileStore(filepath.Join(t.TempDir(), "state.pb"))
	var first *messagepb.SendRequest
	var replied *messagepb.Entry
	calls := 0
	invoke := func(_ context.Context, request proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			return testSession(), nil
		case "message/Send":
			calls++
			send := request.(*messagepb.SendRequest)
			data, err := store.Load()
			if err != nil {
				t.Fatal(err)
			}
			state := &clientpb.RuntimeState{}
			if err := proto.Unmarshal(data, state); err != nil {
				t.Fatal(err)
			}
			if len(state.PendingSends) != 1 || state.PendingSends[0].ClientMsgId != send.ClientMsgId {
				t.Fatal("request submitted before outbox persisted")
			}
			if calls == 1 {
				first = proto.Clone(send).(*messagepb.SendRequest)
				return nil, io.ErrUnexpectedEOF
			}
			if !proto.Equal(first, send) {
				t.Fatalf("replay changed request: first=%v replay=%v", first, send)
			}
			replied = &messagepb.Entry{MsgId: 1, ClientMsgId: send.ClientMsgId, Content: send.Content, Kind: send.Kind}
			return &messagepb.MessageResponse{Message: replied}, nil
		case "message/ListConversations":
			return &messagepb.ListResponse{}, nil
		case "message/ListGroupConversations":
			return &messagepb.ListGroupConversationsResponse{}, nil
		default:
			t.Fatalf("unexpected route %s", route)
			return nil, nil
		}
	}
	a := testRuntime(t, store, invoke)
	if err := a.Login(ctx, "account", "password"); err != nil {
		t.Fatal(err)
	}
	id := a.Snapshot().DeviceInstanceId
	req := &messagepb.SendRequest{
		PeerId: 5, ClientMsgId: "link-1", Kind: messagepb.Kind_KIND_LINK,
		Content: &messagepb.MessageContent{Body: &messagepb.MessageContent_Link{Link: &messagepb.LinkContent{Url: "https://example.com"}}},
	}
	if _, err := a.SendMessage(ctx, req); !errors.Is(err, io.ErrUnexpectedEOF) {
		t.Fatalf("want transport error, got %v", err)
	}
	conflict := proto.Clone(req).(*messagepb.SendRequest)
	conflict.Content.GetLink().Title = "different pending content"
	_, err := a.SendMessage(ctx, conflict)
	var typed *MessageError
	if !errors.As(err, &typed) || typed.Code != messagepb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT ||
		typed.Source != "message" || calls != 1 {
		t.Fatalf("local conflict returned %v, %d sends", err, calls)
	}
	if err := a.Close(); err != nil {
		t.Fatal(err)
	}
	b := testRuntime(t, store, invoke)
	if b.Snapshot().DeviceInstanceId != id || b.Snapshot().Session.SessionToken != "session" {
		t.Fatal("device identity or session lost during restart")
	}
	if err := b.Sync(ctx); err != nil {
		t.Fatal(err)
	}
	state := b.Snapshot()
	if calls != 2 || len(state.PendingSends) != 0 || len(state.Conversations) != 1 || len(state.Conversations[0].Messages) != 1 || !proto.Equal(replied, state.Conversations[0].Messages[0]) {
		t.Fatalf("unexpected final state: %v", state)
	}
}

func TestRuntimeStateIsScopedToGateway(t *testing.T) {
	store := NewFileStore(filepath.Join(t.TempDir(), "shared.pb"))
	newGateway := func(raw string) *Gateway {
		t.Helper()
		gateway, err := NewGateway(raw)
		if err != nil {
			t.Fatal(err)
		}
		return gateway
	}
	first, err := NewRuntime(newGateway("https://EXAMPLE.invalid:443/api/"), store)
	if err != nil {
		t.Fatal(err)
	}
	if err := first.operation(t.Context(), func(_ context.Context, state *clientpb.RuntimeState) error {
		state.Session = testSession()
		return first.commit(state)
	}); err != nil {
		t.Fatal(err)
	}
	if err := first.Close(); err != nil {
		t.Fatal(err)
	}
	for _, endpoint := range []string{
		"https://other.invalid/api",
		"http://example.invalid/api",
		"https://example.invalid:444/api",
		"https://example.invalid/other",
	} {
		runtime, err := NewRuntime(newGateway(endpoint), store)
		if !errors.Is(err, ErrStateGateway) {
			if runtime != nil {
				runtime.Close()
			}
			t.Fatalf("opened another gateway's state for %q: %v", endpoint, err)
		}
	}
	same, err := NewRuntime(newGateway("https://example.invalid/api"), store)
	if err != nil {
		t.Fatal(err)
	}
	defer same.Close()
	if same.Snapshot().GetSession().GetSessionToken() != "session" {
		t.Fatal("equivalent gateway did not reopen the original session")
	}
	unbound := NewMemoryStore()
	data, err := proto.Marshal(&clientpb.RuntimeState{Session: testSession()})
	if err != nil {
		t.Fatal(err)
	}
	if err := unbound.Save(data); err != nil {
		t.Fatal(err)
	}
	if _, err := NewRuntime(newGateway("https://example.invalid/api"), unbound); !errors.Is(err, ErrStateGateway) {
		t.Fatalf("state with no gateway binding returned %v", err)
	}
}

type faultStore struct {
	Store
	reject bool
}

func (s *faultStore) Save(data []byte) error {
	if s.reject {
		return io.ErrShortWrite
	}
	return s.Store.Save(data)
}

func TestConfirmRequiresDurablePage(t *testing.T) {
	ctx := t.Context()
	store := &faultStore{Store: NewMemoryStore()}
	confirmations := 0
	rejectConfirm := true
	invoke := func(_ context.Context, request proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			return testSession(), nil
		case "message/Sync":
			if request.(*messagepb.SyncRequest).GetAfter() == 0 {
				return &messagepb.PageResponse{Cursor: 1, Messages: []*messagepb.Entry{{MsgId: 1, ClientMsgId: "incoming"}}}, nil
			}
			return &messagepb.PageResponse{Cursor: 1}, nil
		case "message/ConfirmSync":
			confirmations++
			if rejectConfirm {
				return nil, io.ErrUnexpectedEOF
			}
			return &messagepb.CursorResponse{SyncedThrough: 1}, nil
		default:
			t.Fatalf("unexpected route %s", route)
			return nil, nil
		}
	}
	syncPeer := func(r *Runtime) error {
		return r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
			return r.syncConversation(ctx, state, "session", conversationKey{peer: 5})
		})
	}
	a := testRuntime(t, store, invoke)
	if err := a.Login(ctx, "account", "password"); err != nil {
		t.Fatal(err)
	}
	store.reject = true
	if err := syncPeer(a); !errors.Is(err, io.ErrShortWrite) || confirmations != 0 || len(a.Snapshot().Conversations) != 0 {
		t.Fatalf("page visible or confirmed after save failure: confirmations=%d error=%v", confirmations, err)
	}
	store.reject = false
	if err := syncPeer(a); !errors.Is(err, io.ErrUnexpectedEOF) || confirmations != 1 {
		t.Fatalf("expected confirm error after durable page: confirmations=%d error=%v", confirmations, err)
	}
	if err := a.Close(); err != nil {
		t.Fatal(err)
	}
	b := testRuntime(t, store, invoke)
	before := b.Snapshot().Conversations[0]
	if before.Cursor != 1 || before.ConfirmedCursor != 0 || len(before.Messages) != 1 {
		t.Fatalf("unexpected restored page: %v", before)
	}
	rejectConfirm = false
	if err := syncPeer(b); err != nil {
		t.Fatal(err)
	}
	after := b.Snapshot().Conversations[0]
	if confirmations != 2 || after.Cursor != 1 || after.ConfirmedCursor != 1 || len(after.Messages) != 1 {
		t.Fatalf("retry didn't resume from durable page: confirmations=%d state=%v", confirmations, after)
	}
}

func TestRuntimeRefreshPersistsDeviceAndDropsOldEvents(t *testing.T) {
	ctx := t.Context()
	store := NewMemoryStore()
	refreshed := 0
	invoke := func(_ context.Context, request proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			return testSession(), nil
		case "user/RefreshSession":
			refreshed++
			if request.(*userpb.RefreshSessionRequest).GetSessionToken() != "session" {
				t.Fatal("refresh did not use the active token")
			}
			return &userpb.AuthResponse{
				SessionToken: "rotated", ExpiresAt: time.Now().Add(2 * time.Hour).Unix(),
				DeviceId: "test", Profile: &userpb.Profile{Id: 100},
			}, nil
		case "user/Logout":
			if request.(*userpb.LogoutRequest).GetSessionToken() != "rotated" {
				t.Fatal("logout did not use the refreshed token")
			}
			return &userpb.LogoutResponse{}, nil
		default:
			t.Fatalf("unexpected route %s", route)
			return nil, nil
		}
	}
	r := testRuntime(t, store, invoke)
	if err := r.Login(ctx, "account", "password"); err != nil {
		t.Fatal(err)
	}
	if err := r.operation(ctx, func(_ context.Context, state *clientpb.RuntimeState) error {
		state.Conversations = []*clientpb.ConversationState{{PeerId: 5, Messages: []*messagepb.Entry{{MsgId: 1}}}}
		return r.commit(state)
	}); err != nil {
		t.Fatal(err)
	}
	r.emitForSession("session", &clientpb.RuntimeEvent{Kind: clientpb.EventKind_MESSAGE_NEW, Message: &messagepb.Entry{MsgId: 1}})
	if _, err := r.Invoke(ctx, &userpb.RefreshSessionRequest{SessionToken: "other"}, "user/RefreshSession"); !errors.Is(err, ErrNoSession) {
		t.Fatalf("foreign session refresh returned %v", err)
	}
	result, err := r.Invoke(ctx, &userpb.RefreshSessionRequest{SessionToken: "session"}, "user/RefreshSession")
	if err != nil {
		t.Fatal(err)
	}
	auth := result.(*userpb.AuthResponse)
	previous := testSession()
	if refreshed != 1 || auth.GetSessionToken() != "rotated" || auth.GetDeviceKey() != previous.DeviceKey || auth.GetMqttTopic() != previous.MqttTopic || auth.GetMqttUrl() != previous.MqttUrl {
		t.Fatal("refresh lost active device metadata")
	}
	r.emitForSession("session", &clientpb.RuntimeEvent{Kind: clientpb.EventKind_MESSAGE_NEW, Message: &messagepb.Entry{MsgId: 2}})
	if event := <-r.Events(); event.GetKind() != clientpb.EventKind_STATE {
		t.Fatalf("stale event after refresh: %v", event)
	}
	select {
	case event := <-r.Events():
		t.Fatalf("stale event queued after refresh: %v", event)
	default:
	}
	if err := r.Close(); err != nil {
		t.Fatal(err)
	}
	restarted := testRuntime(t, store, invoke)
	if snapshot := restarted.Snapshot(); !proto.Equal(snapshot.Session, auth) || len(snapshot.Conversations) != 1 {
		t.Fatal("restart did not restore refreshed credentials and cached messages")
	}
	if err := restarted.Logout(ctx); err != nil {
		t.Fatal(err)
	}
	if snapshot := restarted.Snapshot(); snapshot.Session != nil || snapshot.OwnerId != 0 || len(snapshot.Conversations) != 0 {
		t.Fatal("signed-out snapshot exposed cached account data")
	}
}
