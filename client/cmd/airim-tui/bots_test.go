package main

import (
	msg "github.com/nyan233/airim/service/message/client/pb"
	"strings"
	"testing"
)

func TestTUIStreamInPlace(t *testing.T) {
	screen := &chatScreen{}
	tui := terminal{stream: func(prefix, text string) {
		if !screen.replace(prefix, text) {
			screen.appendMessage(text)
		}
	}}
	entry := &msg.Entry{Kind: msg.Kind_KIND_MULTI_BLOCK, MsgId: 4, SenderId: 2}
	var blocks []*msg.Block
	for _, part := range []string{"你", "好", "\n", "world"} {
		blocks = append(blocks, &msg.Block{Type: "content", Kind: msg.Kind_KIND_TEXT, Content: &msg.MessageContent{Body: &msg.MessageContent_Text{Text: &msg.TextContent{Text: part}}}})
		tui.printStream(conversation{peer: 2}, entry, blocks)
	}
	if len(screen.messages) != 1 || !strings.HasSuffix(screen.messages[0], "你好\nworld ▌") {
		t.Fatal(screen.messages)
	}
	tui.printStream(conversation{peer: 2}, entry, append(blocks, &msg.Block{Type: "end"}))
	if len(screen.messages) != 1 || !strings.HasSuffix(screen.messages[0], "你好\nworld") {
		t.Fatal(screen.messages)
	}
	if strings.Contains(string(maskedDraft([]rune("/bot-invite bi_secret all"))), "secret") {
		t.Fatal("bot invitation shown")
	}
}
