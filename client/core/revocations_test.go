package core

import (
	"context"
	"errors"
	"io"
	"slices"
	"testing"

	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

func TestOfflineRevocationsWithoutNewMessages(t *testing.T) {
	store := &faultStore{Store: NewMemoryStore()}
	ctx := t.Context()
	var head int64
	var pages, checks, blocks int
	invoke := func(_ context.Context, req proto.Message, route string) (proto.Message, error) {
		switch route {
		case "message/ListConversations":
			return &msg.ListResponse{Conversations: []*msg.Conversation{{
				PeerId: 2, LatestMsgId: 1, LatestRevocationSeq: proto.Int64(head),
			}}}, nil
		case "message/ListGroupConversations":
			return &msg.ListGroupConversationsResponse{Conversations: []*msg.Conversation{{
				GroupId: "group", LatestMsgId: 1, OwnRead: &msg.ReadState{}, LatestRevocationSeq: proto.Int64(head),
			}}}, nil
		case "message/Sync":
			pages++
			q := req.(*msg.SyncRequest)
			page := &msg.PageResponse{Cursor: 1}
			if q.GetAfter() == 0 {
				e := &msg.Entry{MsgId: 1, SentAtMs: 1, Kind: msg.Kind_KIND_TEXT, Content: &msg.MessageContent{}}
				if q.GroupId != "" {
					e.Kind, e.Content = msg.Kind_KIND_MULTI_BLOCK, nil
				}
				page.Messages = []*msg.Entry{e}
			}
			return page, nil
		case "message/ConfirmSync":
			return &msg.CursorResponse{SyncedThrough: 1}, nil
		case "message/GetReadState":
			return &msg.ReadResponse{Own: &msg.ReadState{}}, nil
		case "message/ListBlocks":
			blocks++
			if blocks > 1 {
				return &msg.BlocksResponse{}, nil
			}
			return &msg.BlocksResponse{Blocks: []*msg.Block{{
				MsgId: 1, Type: "content", Kind: msg.Kind_KIND_TEXT, Content: &msg.MessageContent{},
			}}}, nil
		case "message/CheckStatus":
			checks++
			q := req.(*msg.CheckStatusRequest)
			if q.AfterRevocationSeq == nil || *q.AfterRevocationSeq != 0 || len(q.MsgIds) != 0 {
				t.Fatalf("unexpected status scan: %v", q)
			}
			return &msg.StatusResponse{Messages: []*msg.EntryStatus{{MsgId: 1, RevocationSeq: 1, RevokedAtMs: 42}}}, nil
		default:
			t.Fatal(route)
			return nil, nil
		}
	}
	r := testRuntime(t, store, invoke)
	state := r.Snapshot()
	state.Session, state.OwnerId = testSession(), 100
	if err := r.commit(state); err != nil {
		t.Fatal(err)
	}
	syncAll := func() {
		t.Helper()
		if err := r.Sync(ctx); err != nil {
			t.Fatal(err)
		}
	}
	syncAll()
	initial := pages
	syncAll()
	if pages != initial || checks != 0 || blocks != 2 {
		t.Fatalf("idle sync: pages %d checks %d blocks %d", pages, checks, blocks)
	}
	r.Close()
	head = 1 // Both revocations happened offline, well past the recall window on return.
	r = testRuntime(t, store, invoke)
	store.reject = true
	if err := r.Sync(ctx); !errors.Is(err, io.ErrShortWrite) {
		t.Fatalf("failed save: %v", err)
	}
	for _, chat := range r.Snapshot().Conversations {
		if chat.GetRevocationSeq() != 0 || chat.Messages[0].RevokedAtMs != 0 {
			t.Fatalf("uncommitted revocation escaped: %v", chat)
		}
	}
	store.reject = false
	syncAll()
	r.Close()
	r = testRuntime(t, store, invoke)
	syncAll()
	if pages != initial || checks != 4 || blocks != 2 {
		t.Fatalf("unexpected retry count: pages %d checks %d blocks %d", pages, checks, blocks)
	}
	for _, chat := range r.Snapshot().Conversations {
		e := chat.Messages[0]
		if chat.GetRevocationSeq() != 1 || chat.Cursor != 1 || chat.ConfirmedCursor != 1 || e.RevokedAtMs != 42 ||
			e.Content != nil || len(chat.Blocks) != 0 || len(chat.PendingStreamIds) != 0 {
			t.Fatalf("stale cached message: %v", chat)
		}
	}
}

func TestRevocationResumeAfterGap(t *testing.T) {
	store := NewMemoryStore()
	var afters []int64
	invoke := func(_ context.Context, req proto.Message, route string) (proto.Message, error) {
		q := req.(*msg.CheckStatusRequest)
		after := *q.AfterRevocationSeq
		afters = append(afters, after)
		page := &msg.StatusResponse{}
		for seq := after + 1; seq <= min(after+100, 101); seq++ {
			page.Messages = append(page.Messages, &msg.EntryStatus{MsgId: 102 - seq, RevocationSeq: seq, RevokedAtMs: 20})
		}
		if len(afters) == 2 {
			page.Messages[0].RevocationSeq++ // must not skip 101
		}
		return page, nil
	}
	r := testRuntime(t, store, invoke)
	state := r.Snapshot()
	state.Session, state.OwnerId = testSession(), 100
	chat := conversationFor(state, conversationKey{peer: 2})
	chat.RevocationSeq = proto.Int64(0)
	for i := int64(1); i <= 101; i++ {
		chat.Messages = append(chat.Messages, &msg.Entry{MsgId: i, Content: &msg.MessageContent{}})
	}
	if err := r.syncRevocations(t.Context(), state, "session", chat, proto.Int64(101)); err == nil {
		t.Fatal("accepted a gap")
	}
	r.Close()
	r = testRuntime(t, store, invoke)
	state = r.Snapshot()
	chat = state.Conversations[0]
	if chat.GetRevocationSeq() != 100 || chat.Messages[0].Content == nil || chat.Messages[1].Content != nil {
		t.Fatalf("wrong checkpoint at %d", chat.GetRevocationSeq())
	}
	if err := r.syncRevocations(t.Context(), state, "session", chat, proto.Int64(101)); err != nil {
		t.Fatal(err)
	}
	if !slices.Equal(afters, []int64{0, 100, 100}) || chat.Messages[0].Content != nil || chat.GetRevocationSeq() != 101 {
		t.Fatalf("resume: %v", afters)
	}
}

func TestLegacyRevocationBaseline(t *testing.T) {
	var sizes []int
	r := testRuntime(t, NewMemoryStore(), func(_ context.Context, req proto.Message, _ string) (proto.Message, error) {
		ids := req.(*msg.CheckStatusRequest).MsgIds
		sizes = append(sizes, len(ids))
		page := &msg.StatusResponse{}
		for _, id := range ids {
			item := &msg.EntryStatus{MsgId: id}
			if id == 1 {
				item.RevokedAtMs = 5
			}
			page.Messages = append(page.Messages, item)
		}
		return page, nil
	})
	state := r.Snapshot()
	chat := conversationFor(state, conversationKey{peer: 2})
	for i := int64(1); i <= 101; i++ {
		chat.Messages = append(chat.Messages, &msg.Entry{MsgId: i, SentAtMs: 1, Content: &msg.MessageContent{}})
	}
	for range 2 {
		if err := r.syncRevocations(t.Context(), state, "session", chat, proto.Int64(0)); err != nil {
			t.Fatal(err)
		}
	}
	if !slices.Equal(sizes, []int{100, 1}) || chat.Messages[0].Content != nil || chat.RevocationSeq == nil {
		t.Fatalf("legacy history %v", sizes)
	}
}

func TestLegacyRevocationResumeAfterTimeout(t *testing.T) {
	store := NewMemoryStore()
	var starts []int64
	invoke := func(_ context.Context, req proto.Message, _ string) (proto.Message, error) {
		q := req.(*msg.CheckStatusRequest)
		if q.AfterRevocationSeq != nil {
			if *q.AfterRevocationSeq != 7 {
				t.Fatalf("skipped concurrent revocation: %v", q)
			}
			// This was revoked after the first batch was already checked.
			return &msg.StatusResponse{Messages: []*msg.EntryStatus{{MsgId: 1, RevokedAtMs: 42, RevocationSeq: 8}}}, nil
		}
		starts = append(starts, q.MsgIds[0])
		if len(starts) == 2 {
			return nil, context.DeadlineExceeded
		}
		page := &msg.StatusResponse{}
		for _, id := range q.MsgIds {
			page.Messages = append(page.Messages, &msg.EntryStatus{MsgId: id})
		}
		return page, nil
	}
	r := testRuntime(t, store, invoke)
	state := r.Snapshot()
	state.Session, state.OwnerId = testSession(), 100
	chat := conversationFor(state, conversationKey{peer: 2})
	for i := int64(1); i <= 101; i++ {
		chat.Messages = append(chat.Messages, &msg.Entry{MsgId: i, Content: &msg.MessageContent{}})
	}
	if err := r.syncRevocations(t.Context(), state, "session", chat, proto.Int64(7)); !errors.Is(err, context.DeadlineExceeded) {
		t.Fatalf("unexpected interruption: %v", err)
	}
	r.Close()
	r = testRuntime(t, store, invoke)
	state = r.Snapshot()
	chat = state.Conversations[0]
	if chat.RevocationCheckNextId != 101 || chat.GetRevocationSeq() != 7 {
		t.Fatalf("failed to save legacy check at %d, seq %d", chat.RevocationCheckNextId, chat.GetRevocationSeq())
	}
	if err := r.syncRevocations(t.Context(), state, "session", chat, proto.Int64(8)); err != nil {
		t.Fatal(err)
	}
	if !slices.Equal(starts, []int64{1, 101, 101}) || chat.RevocationCheckNextId != 0 ||
		chat.GetRevocationSeq() != 8 || chat.Messages[0].Content != nil {
		t.Fatalf("failed to resume: %v, seq %d", starts, chat.GetRevocationSeq())
	}
}
