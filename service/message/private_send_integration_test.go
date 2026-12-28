//go:build integration

package message

import (
	"context"
	"errors"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	botpb "github.com/nyan233/airim/service/bot/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
)

type privateChecks struct {
	revoked      atomic.Bool
	requireE2EE  atomic.Bool
	profileCalls atomic.Int32
	mu           sync.Mutex
	events       []*botpb.PublishMessageRequest
}

func (p *privateChecks) PublishMessage(_ *lrpcctx.Context, req *botpb.PublishMessageRequest) (*botpb.PublishMessageResponse, error) {
	p.mu.Lock()
	defer p.mu.Unlock()
	p.events = append(p.events, req)
	if req.Event.PeerId == 5 {
		return nil, errors.New("bot unavailable")
	}
	return &botpb.PublishMessageResponse{}, nil
}

func (p *privateChecks) published() []*botpb.PublishMessageRequest {
	p.mu.Lock()
	defer p.mu.Unlock()
	return p.events
}

type concurrentBus struct {
	recordingBus
	mu sync.Mutex
}

func (b *concurrentBus) PublishBatch(ctx context.Context, req *mqpb.PublishBatchRequest) (*mqpb.PublishBatchResponse, error) {
	b.mu.Lock()
	defer b.mu.Unlock()
	return b.recordingBus.PublishBatch(ctx, req)
}

func (p *privateChecks) CheckRelationship(_ *lrpcctx.Context, _ *contactpb.RelationshipRequest) (*contactpb.RelationshipResponse, error) {
	return &contactpb.RelationshipResponse{Status: &contactpb.Status{}, Accepted: !p.revoked.Load()}, nil
}

func (*privateChecks) ListMyGroups(_ *lrpcctx.Context, _ *grouppb.ListMyGroupsRequest) (*grouppb.GroupsResponse, error) {
	return &grouppb.GroupsResponse{Status: &grouppb.Status{}, Groups: []*grouppb.Group{{GroupId: "empty"}, {GroupId: "room"}}, NextGroupId: "room"}, nil
}

func (p *privateChecks) GetChatPolicy(_ *lrpcctx.Context, req *userpb.ChatPolicyRequest) (*userpb.ChatPolicyResponse, error) {
	policy := &userpb.ChatPolicyResponse{Status: &userpb.Status{}, RequireE2Ee: p.requireE2EE.Load()}
	if req.PeerId != 5 { // Simulate a pre-upgrade User replica for peer 5.
		isBot := req.PeerId == 2
		policy.PeerIsBot = &isBot
	}
	return policy, nil
}

func (p *privateChecks) GetProfile(_ *lrpcctx.Context, req *userpb.GetProfileRequest) (*userpb.ProfileResponse, error) {
	p.profileCalls.Add(1)
	if req.UserId == 5 {
		return nil, errors.New("profile unavailable")
	}
	return &userpb.ProfileResponse{Status: &userpb.Status{}, Profile: &userpb.Profile{Id: req.UserId, IsBot: req.UserId == 2}}, nil
}

func (p *privateChecks) serve(t *testing.T, name, env string) {
	t.Helper()
	l, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	port := l.Addr().(*net.TCPAddr).Port
	t.Setenv(env, l.Addr().String())
	l.Close()
	path := filepath.Join(t.TempDir(), "services.json")
	body := fmt.Sprintf(`[{"service":%q,"ports":[{"kind":"rpc","port":%d}]}]`, name, port)
	if err := os.WriteFile(path, []byte(body), 0600); err != nil {
		t.Fatal(err)
	}
	t.Setenv("AIRIM_SERVICES_FILE", path)
	t.Setenv("AIRIM_BIND_HOST", "127.0.0.1")
	ctx, stop := context.WithCancel(t.Context())
	ready, done := make(chan struct{}), make(chan error, 1)
	go func() {
		done <- rpc.ServeWithLifecycle(ctx, name, p, rpc.Lifecycle{Ready: func() { close(ready) }})
	}()
	select {
	case err := <-done:
		stop()
		t.Fatal(err)
	case <-time.After(5 * time.Second):
		stop()
		t.Fatal("RPC startup timeout")
	case <-ready:
		t.Cleanup(func() {
			stop()
			if err := <-done; err != nil {
				t.Error(err)
			}
		})
	}
}

func TestRequireE2EEPreservesCommittedRetry(t *testing.T) {
	dbtest.Isolate(t)
	checks := new(privateChecks)
	checks.serve(t, "contact", "AIRIM_CONTACT_ADDR")
	checks.serve(t, "user", "AIRIM_USER_ADDR")
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1", DeviceID: "phone"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	bus := new(concurrentBus)
	s.direct.bus = bus
	req := &pb.SendRequest{PeerId: 3, ClientMsgId: "first", Kind: pb.Kind_KIND_TEXT,
		Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: "hello"}}}}
	if _, err := s.Send(ctx, req); err != nil {
		t.Fatal(err)
	}
	published := len(bus.messages)
	if published == 0 {
		t.Fatal("first send did not publish any sync hints")
	}
	checks.requireE2EE.Store(true)
	if got, err := s.Send(ctx, req); err != nil || got.GetMessage().GetMsgId() != 1 {
		t.Fatalf("committed retry: %v, %v", got, err)
	}
	req.ClientMsgId = "new"
	var remote *rpc.RemoteError
	if _, err := s.Send(ctx, req); !errors.As(err, &remote) || remote.Source != "message" || remote.Code != int32(pb.ErrorCode_MESSAGE_E2EE_REQUIRED) || len(bus.messages) != published {
		t.Fatalf("expected rejection without new sync hints: %v, got %d, want %d", err, len(bus.messages), published)
	}
}

func TestPrivateBotEventRouting(t *testing.T) {
	dbtest.Isolate(t)
	t.Setenv("AIRIM_BOT_EVENTS", "on")
	checks := new(privateChecks)
	checks.serve(t, "contact", "AIRIM_CONTACT_ADDR")
	checks.serve(t, "user", "AIRIM_USER_ADDR")
	checks.serve(t, "bot", "AIRIM_BOT_ADDR")
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1", DeviceID: "phone"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	bus := new(concurrentBus)
	s.direct.bus = bus
	for _, tc := range []struct {
		peer    int64
		wantBot bool
	}{{3, false}, {2, true}, {5, true}} {
		checks.revoked.Store(false)
		n := checks.profileCalls.Load()
		before := len(checks.published())
		_, err := s.Send(ctx, &pb.SendRequest{
			PeerId: tc.peer, ClientMsgId: "first", Kind: pb.Kind_KIND_TEXT,
			Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: "hello"}}},
		})
		if err != nil || checks.profileCalls.Load() != n {
			t.Fatalf("send to %d: unexpected profile lookup or error %v", tc.peer, err)
		}
		checks.revoked.Store(true) // Removing a contact must not block revocation.
		res, err := s.Revoke(ctx, &pb.MessageRequest{PeerId: tc.peer, MsgId: 1})
		if err != nil || res.GetMessage().GetRevokedAtMs() == 0 || checks.profileCalls.Load() != n+1 {
			t.Fatalf("revoke for %d: %v, %v", tc.peer, res, err)
		}
		got := checks.published()[before:]
		var want []botpb.PublishMessageRequest_Kind
		if tc.wantBot {
			want = []botpb.PublishMessageRequest_Kind{botpb.PublishMessageRequest_NEW, botpb.PublishMessageRequest_REVOKED}
		}
		if len(got) != len(want) {
			t.Fatalf("peer %d: events=%v, want %v", tc.peer, got, want)
		}
		for i, kind := range want {
			e := got[i].GetEvent()
			if got[i].Kind != kind || e.GetPeerId() != tc.peer || e.SenderId != 1 || e.MsgId != 1 {
				t.Fatalf("peer %d, want %v: %v", tc.peer, kind, got[i])
			}
		}
	}
	if len(bus.messages) != 12 {
		t.Fatalf("private sync hints: got %d, want 12", len(bus.messages))
	}
}

func TestConcurrentFirstPrivateSend(t *testing.T) {
	dbtest.Isolate(t)
	t.Setenv("AIRIM_BOT_EVENTS", "on")
	checks := new(privateChecks)
	checks.serve(t, "contact", "AIRIM_CONTACT_ADDR")
	checks.serve(t, "user", "AIRIM_USER_ADDR")
	checks.serve(t, "bot", "AIRIM_BOT_ADDR")
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "gateway"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	bus := new(concurrentBus)
	s.direct.bus = bus
	target := conversationTarget{owner: 1, peer: 2, device: "origin"}
	send := func(id, text string) (*pb.MessageResponse, error) {
		return s.send(ctx, target, &pb.SendRequest{
			PeerId: 2, ClientMsgId: id, Kind: pb.Kind_KIND_TEXT,
			Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: text}}},
		}, nil)
	}
	var wg sync.WaitGroup
	start := make(chan struct{})
	for range 12 {
		wg.Add(1)
		go func() {
			defer wg.Done()
			<-start
			got, err := send("first", "hello")
			if err != nil || got.GetMessage().GetMsgId() != 1 || got.GetMessage().GetContent().GetText().GetText() != "hello" {
				t.Errorf("concurrent retry: %v, %v", got, err)
			}
		}()
	}
	close(start)
	wg.Wait()
	checks.revoked.Store(true)
	if got, err := send("first", "hello"); err != nil || got.GetMessage().GetMsgId() != 1 {
		t.Fatalf("retry after removal: %v, %v", got, err)
	}
	for _, tc := range []struct {
		id, body string
		code     pb.ErrorCode
	}{
		{"first", "changed", pb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT},
		{"second", "hello", pb.ErrorCode_MESSAGE_FORBIDDEN},
	} {
		var remote *rpc.RemoteError
		if _, err := send(tc.id, tc.body); !errors.As(err, &remote) || remote.Code != int32(tc.code) {
			t.Fatalf("expected %v, got %v", tc.code, err)
		}
	}
	checks.revoked.Store(false)
	if got, err := send("second", "again"); err != nil || got.GetMessage().GetMsgId() != 2 {
		t.Fatalf("existing pair: %v, %v", got, err)
	}
	if events := checks.published(); len(events) != 2 || len(bus.messages) != 4 {
		t.Fatalf("bot events=%d, push hints=%d", len(events), len(bus.messages))
	}

	// A conflict on the last CTE must also roll back the sequence advance.
	c, err := target.find(ctx, s.db)
	if err != nil || c == nil || c.latest != 2 {
		t.Fatalf("private stream: %v, %v", c, err)
	}
	conflict := &model.Payload{Key: key(c.id, 3), Data: []byte{1}}
	if _, err := s.db.Insert(ctx, conflict); err != nil {
		t.Fatal(err)
	}
	if _, err := send("third", "rollback"); err == nil || len(bus.messages) != 4 || len(checks.published()) != 2 {
		t.Fatalf("failed batch published hints: %v", err)
	}
	if _, err := s.db.Delete(ctx, conflict, eq("record_key", conflict.Key)); err != nil {
		t.Fatal(err)
	}
	if got, err := send("third", "retry"); err != nil || got.GetMessage().GetMsgId() != 3 || len(checks.published()) != 3 {
		t.Fatalf("retry after rollback: %v, %v", got, err)
	}

	// Simultaneous first messages in opposite directions must share a pair.
	seq := make(chan int64, 2)
	for _, sender := range []int64{3, 4} {
		wg.Add(1)
		go func() {
			defer wg.Done()
			dest := conversationTarget{owner: sender, peer: 7 - sender, device: "origin"}
			got, err := s.send(ctx, dest, &pb.SendRequest{
				PeerId: dest.peer, ClientMsgId: "same", Kind: pb.Kind_KIND_TEXT,
				Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: "both"}}},
			}, nil)
			if err != nil {
				t.Error(err)
			}
			seq <- got.GetMessage().GetMsgId()
		}()
	}
	wg.Wait()
	if a, b := <-seq, <-seq; min(a, b) != 1 || max(a, b) != 2 || len(bus.messages) != 10 {
		t.Fatalf("opposite sends: %d, %d, hints=%d", a, b, len(bus.messages))
	}
	stale, entry, err := s.checkPrivateRetry(ctx, target, "fourth", "unused")
	if err != nil || stale == nil || entry != nil || stale.latest != 3 {
		t.Fatalf("preflight: %v, %v, %v", stale, entry, err)
	}
	for range 12 {
		wg.Add(1)
		go func() {
			defer wg.Done()
			got, err := send("fourth", "race")
			if err != nil || got.GetMessage().GetMsgId() != 4 {
				t.Errorf("existing pair retry: %v, %v", got, err)
			}
		}()
	}
	wg.Wait()
	if err := s.db.Transact(ctx, false, func(tx *db.Tx) error {
		got, err := advanceCheckedPrivate(ctx, tx, stale)
		if got != nil || stale.latest != 3 {
			t.Fatalf("advanced a stale private stream: %v", got)
		}
		return err
	}); err != nil || len(bus.messages) != 12 || len(checks.published()) != 4 {
		t.Fatalf("stale snapshot: %v, hints=%d", err, len(bus.messages))
	}
}
