package bot

import (
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	json "github.com/nyan233/jjs-go"
)

type replyMessages struct {
	messageClient
	sent   []*msg.BotSendRequest
	blocks []*msg.AppendBlockRequest
	ends   []*msg.FinishStreamRequest
}

func (m *replyMessages) SendAsBot(_ context.Context, r *msg.BotSendRequest) (*msg.MessageResponse, error) {
	m.sent = append(m.sent, r)
	return &msg.MessageResponse{Message: &msg.Entry{MsgId: int64(100 + len(m.sent))}}, nil
}
func (m *replyMessages) AppendBlock(_ context.Context, r *msg.AppendBlockRequest) (*msg.BlockResponse, error) {
	m.blocks = append(m.blocks, r)
	return &msg.BlockResponse{BlockId: r.ExpectedLastBlockId + 1}, nil
}
func (m *replyMessages) FinishStream(_ context.Context, r *msg.FinishStreamRequest) (*msg.BlockResponse, error) {
	m.ends = append(m.ends, r)
	return &msg.BlockResponse{}, nil
}
func (*replyMessages) GetBotVisibleMessage(_ context.Context, r *msg.BotEvent) (*msg.MessageResponse, error) {
	return &msg.MessageResponse{Message: &msg.Entry{MsgId: r.MsgId, SenderId: r.SenderId, Kind: msg.Kind_KIND_TEXT, Content: replyText("user")}}, nil
}
func replyText(v string) *msg.MessageContent {
	return &msg.MessageContent{Body: &msg.MessageContent_Text{Text: &msg.TextContent{Text: v}}}
}

func TestReplyPrivateAndGroupShareGrantAcrossReplicas(t *testing.T) {
	s, d := webhookFixture(t, "https://example.invalid")
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "message"})
	s.master = []byte("shared test key")
	out := new(replyMessages)
	replica := &Server{sessions: testValkey(t), statePrefix: s.statePrefix, master: s.master, messages: out}
	merchant := rpc.WithIdentity(ctx, rpc.Identity{Type: "bot", Key: d.bot.Id, SessionHash: d.bot.TokenHash})
	private := *d.install
	private.Id, private.RecordKey, private.ConversationId = "ins_dm", "dm", "oc_dm"
	private.TargetId, private.GroupId, private.Mode, private.Boundary = 12, "", int64(pb.ReceiveMode_ALL), 0
	_, err := s.db.Insert(ctx, &private)
	if err != nil {
		t.Fatal(err)
	}
	when := nowMS() - 1000
	ref := &msg.BotEvent{SenderId: 12, PeerId: d.bot.UserId, MsgId: 1, SentAtMs: when}
	if _, err = s.PublishMessage(ctx, &pb.PublishMessageRequest{Kind: pb.PublishMessageRequest_NEW, Event: ref}); err != nil {
		t.Fatal(err)
	}
	m := s.bus.(*webhookBus).messages[0]
	if _, err = s.db.Update(ctx, &model.Delivery{}, db.Set{"attempts": int64(1), "state": "sent"}, eq("event_id", m.EventId)); err != nil {
		t.Fatal(err)
	}
	token := s.replyToken(d.bot, 12, m.EventId)
	req := &pb.SendRequest{ReplyToken: token, ClientMsgId: "answer", Kind: msg.Kind_KIND_TEXT, Content: replyText("yes")}
	if _, err = replica.SendMessage(merchant, req); err != nil {
		t.Fatal(err)
	}
	if len(out.sent) != 1 || out.sent[0].PeerId != 12 || out.sent[0].InitiatorId != 12 || out.sent[0].GroupId != "" {
		t.Fatal("wrong private target")
	}
	other := rpc.WithIdentity(ctx, rpc.Identity{Type: "bot", Key: "bot_other", SessionHash: d.bot.TokenHash})
	if _, err = replica.SendMessage(other, req); err == nil {
		t.Fatal("foreign bot used token")
	}
	foreign := *d.bot
	foreign.MerchantId++
	req.ReplyToken = s.replyToken(&foreign, 12, m.EventId)
	if _, err = replica.SendMessage(merchant, req); err == nil {
		t.Fatal("foreign merchant used token")
	}
	req.ReplyToken = token
	group := &msg.BotEvent{SenderId: 12, MsgId: 16, GroupId: d.install.GroupId, SentAtMs: when + 1}
	if _, err = s.PublishMessage(ctx, &pb.PublishMessageRequest{Kind: pb.PublishMessageRequest_NEW, Event: group, MentionedUserIds: []int64{d.bot.UserId}}); err != nil {
		t.Fatal(err)
	}
	if _, err = replica.SendMessage(merchant, req); err == nil {
		t.Fatal("private token survived group mention")
	}
	if _, err = s.PublishMessage(ctx, &pb.PublishMessageRequest{Kind: pb.PublishMessageRequest_REVOKED, Event: group}); err != nil {
		t.Fatal(err)
	}
	if _, err = replica.SendMessage(merchant, req); err == nil || len(out.sent) != 1 {
		t.Fatal("revocation reactivated an older token")
	}
}

func TestReplyTokenRotationAndScope(t *testing.T) {
	events := make(chan eventData, 16)
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var e event
		raw, err := io.ReadAll(r.Body)
		if err != nil || json.Unmarshal(raw, &e) != nil {
			t.Error("invalid callback")
			w.WriteHeader(400)
			return
		}
		events <- e.Data
		w.Header().Set("Content-Type", "application/json")
		_, _ = io.WriteString(w, `{"code":0,"kind":1,"content":{"text":{"text":"ignored"}}}`)
	}))
	defer server.Close()
	s, d := webhookFixture(t, server.URL)
	messages := new(replyMessages)
	s.messages = messages
	msgCtx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "message"})
	mqCtx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "mq"})
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "bot", Key: d.bot.Id, SessionHash: d.bot.TokenHash})
	if _, err := s.db.Update(ctx, d.install, db.Set{"mode": int64(pb.ReceiveMode_ALL)}, eq("id", d.install.Id)); err != nil {
		t.Fatal(err)
	}
	publish := func(user, id, when int64) *mqpb.Message {
		t.Helper()
		bus := s.bus.(*webhookBus)
		before := len(bus.messages)
		_, err := s.PublishMessage(msgCtx, &pb.PublishMessageRequest{Kind: pb.PublishMessageRequest_NEW, Event: &msg.BotEvent{SenderId: user, GroupId: d.install.GroupId, MsgId: id, SentAtMs: when}})
		if err != nil || len(bus.messages) != before+1 {
			t.Fatalf("publish %d: %v", id, err)
		}
		return bus.messages[before]
	}
	deliver := func(m *mqpb.Message) eventData {
		t.Helper()
		if _, err := s.HandleWebhook(mqCtx, &mqpb.DeliveryRequest{SubscriptionId: webhookSubscription, Message: m}); err != nil {
			t.Fatal(err)
		}
		select {
		case e := <-events:
			return e
		default:
			t.Fatal("missing webhook")
			return eventData{}
		}
	}
	wantDenied := func(err error) {
		t.Helper()
		var e *rpc.RemoteError
		if !errors.As(err, &e) || e.Code != int32(pb.ErrorCode_BOT_FORBIDDEN) {
			t.Fatalf("expected forbidden, got %v", err)
		}
	}
	request := func(token string) *pb.SendRequest {
		return &pb.SendRequest{ReplyToken: token, ClientMsgId: "first", Kind: msg.Kind_KIND_TEXT, Content: replyText("reply")}
	}
	when := nowMS() - 500
	first := deliver(publish(12, 16, when))
	if first.ReplyToken == "" || first.ReplyExpiresAtMs != when+replyTTL.Milliseconds() || len(messages.sent) != 0 {
		t.Fatal("webhook did not issue a standalone grant")
	}
	_, err := s.SendMessage(ctx, request(first.ReplyToken+"x"))
	wantDenied(err)
	bad := request(first.ReplyToken)
	bad.ConversationId = d.install.ConversationId
	if _, err = s.SendMessage(ctx, bad); err == nil {
		t.Fatal("accepted alternate destination")
	}
	active := request("")
	active.ConversationId = d.install.ConversationId
	_, err = s.SendMessage(ctx, active)
	wantDenied(err)
	st, err := s.StartStream(ctx, request(first.ReplyToken))
	if err != nil || st.GetStreamId() == "" || len(messages.sent) != 1 || messages.sent[0].InitiatorId != 12 || messages.sent[0].GroupId != d.install.GroupId {
		t.Fatalf("start: %v", err)
	}
	appendTo := func(id, token, key string) error {
		_, err := s.AppendStream(ctx, &pb.AppendRequest{StreamId: id, ReplyToken: token, ClientBlockId: key, Kind: msg.Kind_KIND_TEXT, Content: replyText("block")})
		return err
	}
	wantDenied(appendTo(st.StreamId, "", "1"))
	other := deliver(publish(13, 17, when))
	wantDenied(appendTo(st.StreamId, other.ReplyToken, "1"))
	if err = appendTo(st.StreamId, first.ReplyToken, "1"); err != nil {
		t.Fatal(err)
	}
	latest := publish(12, 19, when)
	// Same timestamp and pending MQ delivery. The previous stream is already fenced.
	wantDenied(appendTo(st.StreamId, first.ReplyToken, "2"))
	_, err = s.FinishStream(ctx, &pb.FinishRequest{StreamId: st.StreamId, ReplyToken: first.ReplyToken})
	wantDenied(err)
	_, err = s.SendMessage(ctx, request(first.ReplyToken))
	wantDenied(err)
	second := deliver(latest)
	if second.ReplyToken == "" || second.ReplyToken == first.ReplyToken {
		t.Fatal("token was not replaced")
	}
	wantDenied(appendTo(st.StreamId, second.ReplyToken, "2"))
	if late := deliver(publish(12, 18, when)); late.ReplyToken != "" {
		t.Fatal("a delayed event replaced a newer grant")
	}
	s.finishStaleReplies(ctx)
	if len(messages.ends) != 1 || messages.ends[0].Normal || messages.ends[0].Stream.MsgId != 101 || len(messages.blocks) != 1 {
		t.Fatal("missing terminal block or accepted stale block")
	}
	if _, err = s.SendMessage(ctx, request(other.ReplyToken)); err != nil {
		t.Fatalf("unrelated user: %v", err)
	}
	if messages.sent[1].InitiatorId != 13 {
		t.Fatal("wrong user")
	}
	next, err := s.StartStream(ctx, request(second.ReplyToken))
	if err != nil {
		t.Fatal(err)
	}
	if err = appendTo(next.StreamId, second.ReplyToken, "new"); err != nil {
		t.Fatal(err)
	}
	if _, err = s.FinishStream(ctx, &pb.FinishRequest{StreamId: next.StreamId, ReplyToken: second.ReplyToken}); err != nil {
		t.Fatal(err)
	}
	if len(messages.ends) != 2 || !messages.ends[1].Normal {
		t.Fatal("normal finish lost")
	}
	key, err := s.stateFor(second.ReplyToken, "")
	if err != nil {
		t.Fatal(err)
	}
	if err = s.sessions.Do(ctx, s.sessions.B().Pexpire().Key(key).Milliseconds(1).Build()).Error(); err != nil {
		t.Fatal(err)
	}
	time.Sleep(5 * time.Millisecond)
	_, err = s.SendMessage(ctx, request(second.ReplyToken))
	wantDenied(err)
	if expired := deliver(publish(14, 20, nowMS()-(24*time.Hour).Milliseconds())); expired.ReplyToken != "" {
		t.Fatal("issued expired token")
	}
	current := deliver(publish(12, 21, nowMS()))
	stop, err := s.StartStream(ctx, request(current.ReplyToken))
	if err != nil {
		t.Fatal(err)
	}
	if _, err = s.PublishMessage(msgCtx, &pb.PublishMessageRequest{Kind: pb.PublishMessageRequest_STREAM_CANCELLED, Event: &msg.BotEvent{BotUserId: d.bot.UserId, SenderId: 12, GroupId: d.install.GroupId, MsgId: int64(100 + len(messages.sent))}}); err != nil {
		t.Fatal(err)
	}
	wantDenied(appendTo(stop.StreamId, current.ReplyToken, "1"))
	_, err = s.SendMessage(ctx, request(current.ReplyToken))
	wantDenied(err)

	// Existing proactive sends still require both grants and never accept a reply token on append.
	if _, err = s.db.Update(ctx, d.bot, db.Set{"can_send_message": true}, eq("id", d.bot.Id)); err != nil {
		t.Fatal(err)
	}
	if _, err = s.db.Update(ctx, d.install, db.Set{"can_send_message": true}, eq("id", d.install.Id)); err != nil {
		t.Fatal(err)
	}
	proactive, err := s.StartStream(ctx, active)
	if err != nil {
		t.Fatal(err)
	}
	wantDenied(appendTo(proactive.StreamId, other.ReplyToken, "1"))
	if err = appendTo(proactive.StreamId, "", "1"); err != nil {
		t.Fatal(err)
	}
	if _, err = s.FinishStream(ctx, &pb.FinishRequest{StreamId: proactive.StreamId}); err != nil {
		t.Fatal(err)
	}
}
