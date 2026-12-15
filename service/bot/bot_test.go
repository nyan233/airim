package bot

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"fmt"
	"io"
	"net/netip"
	"strings"
	"testing"

	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	json "github.com/nyan233/jjs-go"
)

const textFrame = "id: 1\r\nevent: block\r\ndata: {\"kind\":1,\"content\":{\"text\":{\"text\":\"A\\n\"}}}\r\n\r\n"
const endFrame = "event: done\ndata: {}\n\n"

func TestSSEOrdinaryMessagesAndReplay(t *testing.T) {
	input := ": heartbeat\r\n\r\nevent: start\ndata: {}\n\n" + textFrame + textFrame +
		"event: status\ndata: {}\n\nid: 2\nevent: block\ndata: {\"kind\":3,\ndata: \"content\":{\"media\":{\"resource_id\":\"or_example\"}}}\n\n" + endFrame
	var blocks []*msg.SendRequest
	err := readSSE(strings.NewReader(input), func(id int, b *msg.SendRequest) error {
		if id != len(blocks)+1 {
			t.Fatalf("out-of-order SSE id %d", id)
		}
		blocks = append(blocks, b)
		return nil
	})
	if err != nil || len(blocks) != 2 || blocks[0].Content.GetText().Text != "A\n" || blocks[1].Kind != msg.Kind_KIND_IMAGE || blocks[1].Content.GetMedia().ResourceId != "or_example" {
		t.Fatalf("unexpected SSE result: %v %v", blocks, err)
	}
}

func TestSSERejectsIncompleteConflictingOrInvalidEvents(t *testing.T) {
	for _, v := range []string{
		textFrame,
		textFrame + "event: error\ndata: {}\n\n",
		textFrame + strings.Replace(textFrame, "A", "B", 1) + endFrame,
		strings.Replace(textFrame, "id: 1", "id: 2", 1) + endFrame,
		strings.Replace(textFrame, "\"kind\":1", "\"peer_id\":7,\"kind\":1", 1) + endFrame,
		"event: block\nid: 1\ndata: {\"text\":\"legacy\"}\n\n" + endFrame,
		"event: block\nid: 1\ndata: " + strings.Repeat("a", 70000) + "\n\n" + endFrame,
	} {
		if err := readSSE(strings.NewReader(v), func(int, *msg.SendRequest) error { return nil }); err == nil {
			t.Errorf("accepted %.80q", v)
		}
	}
	fail := func(int, *msg.SendRequest) error { t.Fatal("start created an empty message"); return nil }
	if err := readSSE(strings.NewReader("event: start\ndata: {}\n\n"+endFrame), fail); err != nil {
		t.Fatal(err)
	}
	if err := readSSE(strings.NewReader(textFrame+endFrame), func(int, *msg.SendRequest) error { return io.ErrClosedPipe }); err != io.ErrClosedPipe {
		t.Fatalf("append error lost: %v", err)
	}
}

func sampleDestination() destination {
	return destination{&model.Bot{
		Id:         "bot_sample",
		MerchantId: 7,
		UserId:     1837201,
		CanReadAll: true,
	}, &model.Merchant{Id: 7}, &model.Installation{Id: "ins_sample", GroupId: "group_internal", ConversationId: "oc_test", Mode: int64(pb.ReceiveMode_MENTION), Boundary: 15}}
}

func TestReceiveModeAndMerchantIsolation(t *testing.T) {
	s := &Server{master: bytes.Repeat([]byte{0x5b}, 32)}
	d := sampleDestination()
	node := &msg.RichTextNode{Text: "@bot"}
	entry := &msg.Entry{
		Kind:     msg.Kind_KIND_RICH_TEXT,
		SenderId: 9823451,
		MsgId:    16,
		Content:  &msg.MessageContent{Body: &msg.MessageContent_RichText{RichText: &msg.RichTextContent{Nodes: []*msg.RichTextNode{node}}}},
	}
	check := func(want string) {
		t.Helper()
		if got := receiveEvent(d, entry); got != want {
			t.Fatalf("mode %d got %q want %q", d.install.Mode, got, want)
		}
	}
	check("")
	node.MentionUserId = d.bot.UserId
	check("message.mentioned")
	d.install.Mode = int64(pb.ReceiveMode_NONE)
	check("")
	d.install.Mode = int64(pb.ReceiveMode_ALL)
	check("message.mentioned")
	v := &model.Delivery{EventType: "message.mentioned", ActorId: entry.SenderId, MsgId: entry.MsgId}
	body, err := s.payload(d, v, entry)
	if err != nil {
		t.Fatal(err)
	}
	for _, private := range []string{"1837201", "9823451", "group_internal", "mention_user_id", "client_msg_id", "session_token"} {
		if bytes.Contains(body, []byte(private)) {
			t.Fatalf("leaked internal metadata: %s", body)
		}
	}
	var decoded event
	if err = json.Unmarshal(body, &decoded); err != nil || decoded.Data.Content.GetText().GetText() != "@bot" || !strings.HasPrefix(decoded.Data.Sender.UserID, "ou_") {
		t.Fatalf("invalid callback: %s, %v", body, err)
	}
	if s.scoped("ou_", 8, "9823451") == decoded.Data.Sender.UserID || s.scoped("ou_", 7, "9823451") != decoded.Data.Sender.UserID {
		t.Fatal("merchant scope not stable or isolated")
	}
	node.MentionUserId = 0
	check("message.received")
	entry.RevokedAtMs = 1
	check("")
	entry.RevokedAtMs = 0
	entry.MsgId = 15
	check("")
	entry.MsgId = 16
	entry.Kind = msg.Kind_KIND_ENCRYPTED
	check("")
	if permissions(d.bot, &pb.InstallRequest{}) == nil || permissions(d.bot, &pb.InstallRequest{ReceiveMode: pb.ReceiveMode_ALL, CanSendMessage: true}) == nil {
		t.Fatal("expanded missing grants")
	}
}

func TestWebhookRestrictionsAndSignature(t *testing.T) {
	s := &Server{localWebhook: "http://127.0.0.1:38104/hook"}
	if err := s.checkURL(s.localWebhook); err != nil {
		t.Fatal(err)
	}
	for _, url := range []string{"http://127.0.0.1:38104/other", "https://127.0.0.1", "https://[::1]/", "https://user@127.0.0.1", "http://example.org", "https://169.254.169.254"} {
		if err := s.checkURL(url); err == nil {
			t.Errorf("accepted %s", url)
		}
	}
	for _, ip := range []string{"::ffff:127.0.0.1", "::ffff:192.168.1.2", "100.64.1.2", "fe80::1", "fc00::1", "2001:db8::1", "0.0.0.0"} {
		if routable(netip.MustParseAddr(ip)) {
			t.Errorf("routed %s", ip)
		}
	}
	want := hmac.New(sha256.New, []byte("secret"))
	fmt.Fprint(want, "42\nonce\n{}")
	if signature("secret", "42", "once", []byte("{}")) != fmt.Sprintf("%x", want.Sum(nil)) {
		t.Fatal("wrong signing bytes")
	}
	if _, err := s.AdminCreateMerchant(context.Background(), &pb.AdminRequest{}); err == nil {
		t.Fatal("anonymous merchant creation")
	}
}
