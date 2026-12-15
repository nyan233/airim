//go:build cgo

package core

import (
	"bytes"
	"context"
	"database/sql"
	"errors"
	"io"
	"os"
	"path/filepath"
	"testing"

	clientpb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestFailedSQLiteRestoreAndManualRetry(t *testing.T) {
	ctx := t.Context()
	path := filepath.Join(t.TempDir(), "device.pb")
	owner := int64(100)
	blocked, offline := true, false
	sends := 0
	var original *messagepb.SendRequest
	invoke := func(_ context.Context, input proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			session := testSession()
			session.Profile.Id = owner
			return session, nil
		case "user/Logout":
			return &userpb.LogoutResponse{}, nil
		case "user/GetConversationPreferences":
			req := input.(*userpb.GetConversationPreferencesRequest)
			if req.PeerId != 9 || req.SessionToken == "" {
				t.Fatal("wrong conversation preference lookup")
			}
			return &userpb.PreferencesResponse{Preferences: &userpb.ConversationPreferences{Blocked: blocked}}, nil
		case "message/Send":
			sends++
			req := input.(*messagepb.SendRequest)
			if original == nil {
				original = proto.CloneOf(req)
			}
			if req.ClientMsgId == "" || !proto.Equal(req, original) {
				t.Fatal("retry changed id or payload")
			}
			if offline {
				return nil, io.ErrUnexpectedEOF
			}
			if blocked {
				return nil, deniedSend()
			}
			return &messagepb.MessageResponse{Message: &messagepb.Entry{SenderId: owner, MsgId: 42, ClientMsgId: req.ClientMsgId, Kind: req.Kind, Content: req.Content}}, nil
		case "message/ListConversations":
			return &messagepb.ListResponse{}, nil
		case "message/ListGroupConversations":
			return &messagepb.ListGroupConversationsResponse{}, nil
		default:
			t.Fatalf("unexpected route %s", route)
			return nil, nil
		}
	}
	r := testRuntime(t, NewFileStore(path), invoke)
	if err := r.Login(ctx, "owner", "pass"); err != nil {
		t.Fatal(err)
	}
	var typed *MessageError
	if err := r.Send(ctx, 9, "local-only-text"); !errors.As(err, &typed) || typed.Code != messagepb.ErrorCode_MESSAGE_FORBIDDEN {
		t.Fatalf("lost typed error: %v", err)
	}
	checkFailure := func() *clientpb.FailedSend {
		t.Helper()
		s := r.Snapshot()
		if len(s.PendingSends) != 0 || len(s.Conversations) != 0 || len(s.FailedSends) != 1 {
			t.Fatalf("unexpected state: %v", s)
		}
		f := s.FailedSends[0]
		if f.Send.ClientMsgId != original.ClientMsgId || f.CreatedAtMs <= 0 || !f.BlockedByMe || !proto.Equal(f.Send.Content, original.Content) ||
			!proto.Equal(f.Error, ErrorStatus(deniedSend())) {
			t.Fatalf("bad local message: %v", f)
		}
		return f
	}
	first := checkFailure()
	disk, err := os.ReadFile(path)
	if err != nil || bytes.Contains(disk, []byte("local-only-text")) {
		t.Fatalf("failure duplicated in runtime file: %v", err)
	}
	info, err := os.Stat(path + ".sqlite")
	if err != nil || info.Mode().Perm()&0077 != 0 {
		t.Fatalf("expected private SQLite file: %v", err)
	}
	db, err := sql.Open("sqlite3", path+".sqlite")
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	count := func(want int) {
		t.Helper()
		var n int
		err := db.QueryRow("SELECT count(*) FROM failed_messages WHERE owner_id=? AND peer_id=? AND client_msg_id=? AND error_message<>''", 100, 9, original.ClientMsgId).Scan(&n)
		if err != nil || n != want {
			t.Fatalf("expected %d local rows, got %d (%v)", want, n, err)
		}
	}
	count(1)
	if err := r.Close(); err != nil {
		t.Fatal(err)
	}
	// Simulate interruption between committing SQLite and clearing the PB queue.
	var stale clientpb.RuntimeState
	if err := proto.Unmarshal(disk, &stale); err != nil {
		t.Fatal(err)
	}
	stale.PendingSends = []*clientpb.PendingSend{first.Send}
	data, err := proto.Marshal(&stale)
	if err != nil {
		t.Fatal(err)
	}
	if err := NewFileStore(path).Save(data); err != nil {
		t.Fatal(err)
	}
	r = testRuntime(t, NewFileStore(path), invoke)
	checkFailure()
	if err := r.Logout(ctx); err != nil || len(r.Snapshot().FailedSends) != 0 {
		t.Fatalf("logout: %v", err)
	}
	owner = 101
	if err := r.Login(ctx, "other", "pass"); err != nil || len(r.Snapshot().FailedSends) != 0 {
		t.Fatalf("account isolation: %v", err)
	}
	owner = 100
	if err := r.Login(ctx, "owner", "pass"); err != nil {
		t.Fatal(err)
	}
	checkFailure()
	altered := proto.CloneOf(original)
	altered.Content.GetText().Text = "different"
	if _, err := r.SendMessage(ctx, altered); !errors.As(err, &typed) || typed.Code != messagepb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT {
		t.Fatalf("changed body reused key: %v", err)
	}
	if _, err := r.SendMessage(ctx, original); !sendForbidden(err) {
		t.Fatal(err)
	}
	if f := checkFailure(); !proto.Equal(f, first) {
		t.Fatal("failed retry changed original record")
	}
	count(1)
	blocked = false
	if err := r.Sync(ctx); err != nil || sends != 2 {
		t.Fatalf("automatically resent blocked message: %d, %v", sends, err)
	}
	offline = true
	if _, err := r.SendMessage(ctx, original); !errors.Is(err, io.ErrUnexpectedEOF) {
		t.Fatal(err)
	}
	if err := r.Sync(ctx); err != nil || sends != 3 || len(r.Snapshot().PendingSends) != 0 || r.Snapshot().FailedSends[0].BlockedByMe {
		t.Fatal("manual retry entered automatic outbox or stale reason")
	}
	offline = false
	if _, err := r.SendMessage(ctx, original); err != nil {
		t.Fatal(err)
	}
	count(0)
	if err := r.Close(); err != nil {
		t.Fatal(err)
	}
	r = testRuntime(t, NewFileStore(path), invoke)
	s := r.Snapshot()
	if sends != 4 || len(s.PendingSends) != 0 || len(s.FailedSends) != 0 || len(s.Conversations) != 1 || len(s.Conversations[0].Messages) != 1 || s.Conversations[0].Messages[0].MsgId != 42 {
		t.Fatalf("confirmation did not replace failure: %v", s)
	}
}

func TestUnavailableSQLiteDoesNotLeaveDeniedMessageInReplayQueue(t *testing.T) {
	path := filepath.Join(t.TempDir(), "state.pb")
	ctx := t.Context()
	attempts := 0
	invoke := func(_ context.Context, _ proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			return testSession(), nil
		case "message/Send":
			attempts++
			return nil, deniedSend()
		case "user/GetConversationPreferences":
			return nil, io.ErrUnexpectedEOF
		case "message/ListConversations":
			return &messagepb.ListResponse{}, nil
		case "message/ListGroupConversations":
			return &messagepb.ListGroupConversationsResponse{}, nil
		default:
			t.Fatalf("unexpected %s", route)
			return nil, nil
		}
	}
	r := testRuntime(t, NewFileStore(path), invoke)
	if err := r.Login(ctx, "a", "b"); err != nil {
		t.Fatal(err)
	}
	if err := os.Mkdir(path+".sqlite", 0700); err != nil {
		t.Fatal(err)
	}
	if err := r.Send(ctx, 9, "keep draft"); err == nil || sendForbidden(err) {
		t.Fatalf("expected a local storage error, got %v", err)
	}
	if err := r.Sync(ctx); err != nil {
		t.Fatal(err)
	}
	if attempts != 1 || len(r.Snapshot().PendingSends) != 0 || len(r.Snapshot().FailedSends) != 0 {
		t.Fatal("failed to disarm replay after a rejected write")
	}
}
