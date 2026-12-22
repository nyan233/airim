package bot

import (
	"context"
	"errors"
	"fmt"
	"os"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/session"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	"github.com/valkey-io/valkey-go"
)

func testValkey(t *testing.T) valkey.Client {
	t.Helper()
	addr := os.Getenv("AIRIM_SESSION_TEST_VALKEY_ADDR")
	if addr == "" {
		t.Skip("set AIRIM_SESSION_TEST_VALKEY_ADDR to an isolated test store")
	}
	t.Setenv("AIRIM_SESSION_VALKEY_ADDR", addr)
	t.Setenv("AIRIM_SESSION_VALKEY_PASSWORD", "")
	c, err := session.Open()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(c.Close)
	return c
}

type streamMessageStub struct {
	replyMessages
	mu           sync.Mutex
	writing      atomic.Bool
	ids          map[string]int64
	tail         int64
	beforeAppend func()
}

func (m *streamMessageStub) AppendBlock(_ context.Context, r *msg.AppendBlockRequest) (*msg.BlockResponse, error) {
	if !m.writing.CompareAndSwap(false, true) {
		return nil, errors.New("overlapping Message writes")
	}
	defer m.writing.Store(false)
	if m.beforeAppend != nil {
		m.beforeAppend()
	}
	m.mu.Lock()
	defer m.mu.Unlock()
	if prior := m.ids[r.ClientBlockId]; prior != 0 {
		return &msg.BlockResponse{BlockId: prior}, nil
	}
	if r.ExpectedLastBlockId != m.tail {
		return nil, fmt.Errorf("expected tail %d, got %d", m.tail, r.ExpectedLastBlockId)
	}
	if len(m.ends) > 0 {
		return nil, errors.New("append after end")
	}
	m.tail++
	m.ids[r.ClientBlockId] = m.tail
	m.blocks = append(m.blocks, r)
	return &msg.BlockResponse{BlockId: m.tail}, nil
}

func (m *streamMessageStub) FinishStream(ctx context.Context, r *msg.FinishStreamRequest) (*msg.BlockResponse, error) {
	if !m.writing.CompareAndSwap(false, true) {
		return nil, errors.New("overlapping end")
	}
	defer m.writing.Store(false)
	m.mu.Lock()
	defer m.mu.Unlock()
	return m.replyMessages.FinishStream(ctx, r)
}

// Neither replica has a Bot database handle, including for media appends.
func streamFixture(t *testing.T) (context.Context, destination, []*Server, *streamMessageStub, string, string) {
	t.Helper()
	d := sampleDestination()
	d.bot.TokenHash = digest(random(""))
	d.install.Epoch = 1
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "bot", Key: d.bot.Id, SessionHash: d.bot.TokenHash})
	m := &streamMessageStub{ids: map[string]int64{}}
	prefix := random("test:") + ":"
	var replicas []*Server
	for range 2 {
		replicas = append(replicas, &Server{master: []byte("test master"), sessions: testValkey(t), statePrefix: prefix, messages: m})
	}
	v := &model.Delivery{ActorId: 12, EventId: "one", MsgId: 16, EventTime: nowMS() - 5000}
	if err := replicas[0].grantReply(ctx, d, v); err != nil {
		t.Fatal(err)
	}
	token := replicas[0].replyToken(d.bot, 12, v.EventId)
	st, err := replicas[1].StartStream(ctx, &pb.SendRequest{ReplyToken: token, ClientMsgId: "first", Kind: msg.Kind_KIND_TEXT, Content: replyText("first")})
	if err != nil {
		t.Fatal(err)
	}
	return ctx, d, replicas, m, token, st.StreamId
}

func TestStreamStateConcurrentAppendAcrossReplicas(t *testing.T) {
	ctx, d, servers, m, token, id := streamFixture(t)
	s := servers[0]
	key, err := s.stateFor(token, "")
	if err != nil {
		t.Fatal(err)
	}
	ttl := func() int64 {
		v, err := s.sessions.Do(ctx, s.sessions.B().Pttl().Key(key).Build()).ToInt64()
		if err != nil || v <= 0 || v > replyTTL.Milliseconds()-4000 {
			t.Fatalf("bad grant TTL: %d %v", v, err)
		}
		return v
	}
	before := ttl()
	m.beforeAppend = func() { time.Sleep(time.Millisecond) }
	appendOne := func(s *Server, block string) error {
		_, err := s.AppendStream(ctx, &pb.AppendRequest{StreamId: id, ReplyToken: token, ClientBlockId: block, Kind: msg.Kind_KIND_TEXT, Content: replyText(block)})
		return err
	}
	const n = 24
	start := make(chan struct{})
	results := make(chan error, 2*n)
	for i := range 2 * n {
		go func() {
			<-start
			results <- appendOne(servers[i%2], fmt.Sprintf("block-%d", i/2))
		}()
	}
	close(start)
	for range 2 * n {
		if err := <-results; err != nil {
			t.Error(err)
		}
	}
	if m.tail != n || len(m.blocks) != n {
		t.Fatalf("wrote %d blocks for %d unique keys", m.tail, n)
	}
	if err := appendOne(s, m.blocks[0].Content.GetText().Text); err != nil {
		t.Fatal(err)
	}
	media := &pb.AppendRequest{StreamId: id, ReplyToken: token, ClientBlockId: "file", Kind: msg.Kind_KIND_FILE, Content: &msg.MessageContent{Body: &msg.MessageContent_Media{Media: &msg.MediaContent{ResourceId: "or_file"}}}}
	if _, err = s.AppendStream(ctx, media); err == nil {
		t.Fatal("accepted unknown media")
	}
	if err = s.indexResource(ctx, d.bot.Id, "or_file", "resource"); err != nil {
		t.Fatal(err)
	}
	if _, err = servers[1].AppendStream(ctx, media); err != nil {
		t.Fatal(err)
	}
	if m.tail != n+1 || m.blocks[n].Content.GetMedia().ResourceId != "resource" || media.Content.GetMedia().ResourceId != "or_file" {
		t.Fatal("incorrect tail or media mapping")
	}
	if ttl() > before {
		t.Fatal("append extended expiry")
	}
	for _, server := range servers {
		go func() {
			_, err := server.FinishStream(ctx, &pb.FinishRequest{StreamId: id, ReplyToken: token})
			results <- err
		}()
	}
	for range servers {
		if err = <-results; err != nil {
			t.Error(err)
		}
	}
	if len(m.ends) != 1 || appendOne(s, "after") == nil {
		t.Fatal("finish was not terminal and idempotent")
	}
}

func TestStreamStateRotationDuringAppend(t *testing.T) {
	ctx, d, servers, m, token, id := streamFixture(t)
	entered, release := make(chan struct{}), make(chan struct{})
	m.beforeAppend = func() { close(entered); <-release }
	done := make(chan error, 1)
	appendReq := &pb.AppendRequest{StreamId: id, ReplyToken: token, ClientBlockId: "inflight", Kind: msg.Kind_KIND_TEXT, Content: replyText("one")}
	go func() { _, err := servers[0].AppendStream(ctx, appendReq); done <- err }()
	select {
	case <-entered:
	case err := <-done:
		t.Fatalf("append returned early: %v", err)
	case <-time.After(3 * time.Second):
		close(release)
		t.Fatal("append timed out")
	}
	s := servers[1]
	err := s.grantReply(ctx, d, &model.Delivery{ActorId: 12, EventId: "two", MsgId: 17, EventTime: nowMS()})
	close(release)
	if err != nil {
		t.Fatal(err)
	}
	if err = <-done; err == nil {
		t.Fatal("stale append committed progress")
	}
	m.beforeAppend = nil
	if _, err = s.AppendStream(ctx, appendReq); err == nil {
		t.Fatal("revoked token accepted")
	}
	next := s.replyToken(d.bot, 12, "two")
	appendReq.ReplyToken = next
	if _, err = s.AppendStream(ctx, appendReq); err == nil {
		t.Fatal("old stream moved to new grant")
	}
	st, err := s.StartStream(ctx, &pb.SendRequest{ReplyToken: next, ClientMsgId: "new", Kind: msg.Kind_KIND_TEXT, Content: replyText("new")})
	if err != nil {
		t.Fatal(err)
	}
	m.tail = 0
	appendReq.StreamId, appendReq.ClientBlockId = st.StreamId, "next"
	if _, err = servers[0].AppendStream(ctx, appendReq); err != nil {
		t.Fatal(err)
	}
	if m.tail != 1 {
		t.Fatal("new stream inherited old progress")
	}
}

func TestStreamStateExpiredWriterCannotReleaseNewLease(t *testing.T) {
	ctx, _, servers, _, token, id := streamFixture(t)
	first, err := servers[0].writer(ctx, "", token, id)
	if err != nil {
		t.Fatal(err)
	}
	c := servers[0].sessions
	if err = c.Do(ctx, c.B().Pexpire().Key(first.lock).Milliseconds(1).Build()).Error(); err != nil {
		t.Fatal(err)
	}
	second, err := servers[1].writer(ctx, "", token, id)
	if err != nil {
		t.Fatal(err)
	}
	if err = servers[0].releaseWriter(ctx, first, "99"); err == nil {
		t.Fatal("late writer accepted")
	}
	if err = servers[1].releaseWriter(ctx, second, "1"); err != nil {
		t.Fatal(err)
	}
	next, err := servers[0].writer(ctx, "", token, id)
	if err != nil {
		t.Fatal(err)
	}
	if next.last != 1 {
		t.Fatalf("late response changed cursor to %d", next.last)
	}
	if err = servers[0].releaseWriter(ctx, next, ""); err != nil {
		t.Fatal(err)
	}
}

func TestStreamStateFinishDuringAppend(t *testing.T) {
	ctx, _, servers, m, token, id := streamFixture(t)
	entered, resume := make(chan struct{}), make(chan struct{})
	m.beforeAppend = func() { close(entered); <-resume }
	done := make(chan error, 2)
	go func() {
		_, err := servers[0].AppendStream(ctx, &pb.AppendRequest{StreamId: id, ReplyToken: token, ClientBlockId: "last", Kind: msg.Kind_KIND_TEXT, Content: replyText("last")})
		done <- err
	}()
	select {
	case <-entered:
	case err := <-done:
		t.Fatalf("append returned early: %v", err)
	case <-time.After(3 * time.Second):
		close(resume)
		t.Fatal("append timed out")
	}
	go func() {
		_, err := servers[1].FinishStream(ctx, &pb.FinishRequest{StreamId: id, ReplyToken: token})
		done <- err
	}()
	select {
	case err := <-done:
		close(resume)
		<-done
		t.Fatalf("finish overtook the last block: %v", err)
	case <-time.After(20 * time.Millisecond):
		close(resume)
	}
	for range 2 {
		if err := <-done; err != nil {
			t.Error(err)
		}
	}
	if len(m.blocks) != 1 || len(m.ends) != 1 || !m.ends[0].Normal {
		t.Fatal("missing final block or end")
	}
}

func TestStreamStateInvalidatePermissions(t *testing.T) {
	for _, scope := range []string{"merchant", "bot", "installation"} {
		t.Run(scope, func(t *testing.T) {
			ctx, d, servers, m, token, id := streamFixture(t)
			s := servers[0]
			guard := map[string]string{"merchant": s.merchantGuard(d.merchant.Id), "bot": s.botGuard(d.bot.Id), "installation": s.installGuard(d.install.Id)}[scope]
			if err := s.invalidate(ctx, guard, 2); err != nil {
				t.Fatal(err)
			}
			if _, err := servers[1].AppendStream(ctx, &pb.AppendRequest{StreamId: id, ReplyToken: token, ClientBlockId: "blocked", Kind: msg.Kind_KIND_TEXT, Content: replyText("blocked")}); err == nil || len(m.blocks) != 0 {
				t.Fatal("stale permission accepted")
			}
		})
	}
}
