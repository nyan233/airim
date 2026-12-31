package desktop

import (
	"context"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
	contact "github.com/nyan233/airim/client/pb/contact"
	group "github.com/nyan233/airim/client/pb/group"
	msg "github.com/nyan233/airim/client/pb/message"
	user "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
)

func TestNotificationUsesExactUnreadAndGroupSender(t *testing.T) {
	s := testStore(t)
	d := &device{ctx: t.Context(), store: s, support: t.TempDir()}
	a := newAlerts(&host{}, d)
	s.header.Contacts = []*contact.Contact{{PeerId: 8, Remark: "小林"}}
	profile, _ := anypb.New(&user.ProfileResponse{Profile: &user.Profile{Id: 8, Name: "昵称"}})
	groups, _ := anypb.New(&group.GroupsResponse{Groups: []*group.Group{{GroupId: "team", Name: "设计组"}}})
	d.names.observe(7, "test", profile)
	d.names.observe(7, "test", groups)
	text := func(id, sender int64, body string) *msg.Entry {
		return &msg.Entry{MsgId: id, SenderId: sender, Kind: msg.Kind_KIND_TEXT, Content: &msg.MessageContent{Body: &msg.MessageContent_Text{Text: &msg.TextContent{Text: body}}}}
	}
	q := &pb.StoreRequest{Operation: pb.StoreOperation_STORE_COMMIT, OwnerId: 7, Epoch: s.epoch, TxId: 1,
		Changes: []*pb.ConversationState{{GroupId: "team", JoinedRevision: 3, Cursor: 3, Messages: []*msg.Entry{
			text(1, 8, "first"), text(2, 8, "看下\n\u202e设计图"), text(3, 7, "my later message"),
		}}}}
	if _, err := s.exchange(q); err != nil {
		t.Fatal(err)
	}
	n := notification{owner: 7, device: "test", chat: &pb.StoreChat{GroupId: "team", JoinedRevision: 3}, mid: 2}
	view, ok, pending := a.content(n)
	if !ok || pending || view.title != "设计组（2 条未读）" || view.body != "小林：看下 设计图" {
		t.Fatalf("wrong group notification: %v", view)
	}
	n.mid = 3
	if _, ok, _ := a.content(n); ok {
		t.Fatal("notified own message")
	}
	n.mid = 2
	n.chat.JoinedRevision = 4
	if _, ok, _ := a.content(n); ok {
		t.Fatal("outdated membership")
	}
	n.chat.JoinedRevision = 3
	n.device = "other"
	if _, ok, _ := a.content(n); ok {
		t.Fatal("other device")
	}
}

func TestNotificationContentSafety(t *testing.T) {
	zh := locale(false)
	file := func(name string) string {
		return zh.preview(msg.Kind_KIND_FILE, &msg.MessageContent{Body: &msg.MessageContent_Media{Media: &msg.MediaContent{Filename: name}}})
	}
	if file("C:\\work\\report.txt") != "[文件] report.txt" || file("https://invalid.test/download") != "[文件]" {
		t.Fatal("filename")
	}
	rich := &msg.MessageContent{Body: &msg.MessageContent_RichText{RichText: &msg.RichTextContent{Nodes: []*msg.RichTextNode{{Text: "@小林 "}, {Text: "收到"}}}}}
	if zh.preview(msg.Kind_KIND_RICH_TEXT, rich) != "@小林 收到" {
		t.Fatal("rich text")
	}
	if zh.opened("airim-sealed-text-v1", "已验证正文") != "已验证正文" {
		t.Fatal("opened message")
	}
	for _, payload := range []string{`{"type":"media","version":1,"kind":4,"name":"demo.jpg","key":"PRIVATE"}`, "unsafe PRIVATE", `{"key":"PRIVATE"}`} {
		if strings.Contains(zh.opened("airim-sealed-media-v1", payload), "PRIVATE") {
			t.Fatal("descriptor or key escaped")
		}
	}
	if noticeLine("好👩‍🔧早上", 3) != "好👩‍🔧…" {
		t.Fatal("grapheme truncation")
	}
}

func TestForegroundAlertHandOff(t *testing.T) {
	d := &device{ctx: t.Context(), store: testStore(t), support: t.TempDir()}
	h := &host{}
	h.foreground.Store(time.Now().Add(5 * time.Second).UnixMilli())
	c := newCalls(h, d)
	ack, native := 0, 0
	v := ringing()
	c.rpc = func(ctx context.Context, op string, m proto.Message) (*call.CallResponse, error) {
		if m.(*call.SyncRequest).Ringing {
			ack++
		}
		return &call.CallResponse{Update: &call.Update{Call: v}}, nil
	}
	c.ring = func(ref string, n callCard) bool { native++; return true }
	c.mu.Lock()
	c.sync(v.CallId)
	c.mu.Unlock()
	if ack != 0 || native != 0 {
		t.Fatal("premature ring")
	}
	p := &connection{role: pb.DesktopHello_CONTROL}
	if _, err := c.command(d.ctx, p, &pb.DesktopCall{Action: pb.DesktopCall_STATUS, CallId: v.CallId}); err != nil {
		t.Fatal(err)
	}
	h.foreground.Store(0)
	c.focus()
	c.mu.Lock()
	defer c.mu.Unlock()
	if ack != 1 || native != 1 {
		t.Fatalf("ack=%d popup=%d", ack, native)
	}
	c.finish()
}
