package main

import (
	"strings"
	"testing"

	"github.com/gdamore/tcell/v2"
	clientpb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
)

func TestScreenBrandKeepsTitleOnNarrowTerminals(t *testing.T) {
	screen := tcell.NewSimulationScreen("UTF-8")
	if err := screen.Init(); err != nil {
		t.Fatal(err)
	}
	defer screen.Fini()
	view := chatScreen{screen: screen, header: " AirIM"}
	screen.SetSize(9, 5)
	view.draw()
	if got := screenLine(screen, 0); got != " a  AirIM" {
		t.Fatalf("branded header = %q", got)
	}
	_, _, style, _ := screen.GetContent(1, 0)
	fg, bg, attr := style.Decompose()
	if fg != tcell.ColorWhite || bg != tcell.NewHexColor(0x3bc28a) || attr&tcell.AttrItalic == 0 {
		t.Fatalf("unexpected brand style: %v", style)
	}
	screen.SetSize(6, 5)
	view.draw()
	if got := screenLine(screen, 0); got != " AirIM" {
		t.Fatalf("narrow header = %q", got)
	}
}

func TestScreenKeepsMaskedDraftDuringIncomingMessage(t *testing.T) {
	screen := tcell.NewSimulationScreen("UTF-8")
	if err := screen.Init(); err != nil {
		t.Fatal(err)
	}
	defer screen.Fini()
	screen.SetSize(80, 8)

	const command = "/register alice secret-päss ABCDEF0123456789 Alice"
	view := chatScreen{screen: screen}
	lines := make(chan input, 1)
	for _, r := range command {
		view.key(tcell.NewEventKey(tcell.KeyRune, r, 0), lines)
	}
	for i := 0; i < 20; i++ {
		view.append("Earlier message")
	}
	view.append("Incoming message")
	view.draw()
	if line := screenLine(screen, 7); !strings.Contains(line, "/register alice *********** **************** Alice") {
		t.Fatalf("compose row = %q", line)
	}
	if line := screenLine(screen, 5); !strings.Contains(line, "Incoming message") {
		t.Fatalf("last transcript row = %q", line)
	}
	view.key(tcell.NewEventKey(tcell.KeyPgUp, 0, 0), lines)
	view.draw()
	if line := screenLine(screen, 5); !strings.Contains(line, "Earlier message") {
		t.Fatalf("scrolled transcript row = %q", line)
	}
	view.key(tcell.NewEventKey(tcell.KeyEnter, 0, 0), lines)
	if submitted := <-lines; submitted.line != command {
		t.Fatal("submitted command was modified")
	}
}

func TestLiveEchoDoesNotRepeatLocalSend(t *testing.T) {
	var output []string
	c := terminal{out: func(line string) { output = append(output, line) }}
	c.sent[0] = sentMessage{chat: conversation{peer: 7}, id: 5}
	event := &clientpb.RuntimeEvent{
		PeerId: 7,
		Kind:   clientpb.EventKind_MESSAGE_NEW,
		Message: &messagepb.Entry{
			MsgId: 5, SenderId: 6,
			Content: &messagepb.MessageContent{Body: &messagepb.MessageContent_Text{
				Text: &messagepb.TextContent{Text: "\x1b[2Jhello"},
			}},
		},
	}
	c.event(event)
	if len(output) != 0 {
		t.Fatalf("own message echoed to transcript: %q", output)
	}
	event.PeerId = 8
	c.event(event)
	if len(output) != 1 || strings.ContainsRune(output[0], '\x1b') {
		t.Fatalf("message in another conversation = %q", output)
	}
}

func screenLine(screen tcell.SimulationScreen, row int) string {
	cells, width, _ := screen.GetContents()
	var line strings.Builder
	for _, cell := range cells[row*width : (row+1)*width] {
		line.WriteString(string(cell.Runes))
	}
	return line.String()
}

func TestRevocationScrubsEveryDisplayedCopy(t *testing.T) {
	view := chatScreen{messages: []string{"[peer 7 #5] 6: secret", "[peer 8 #5] 6: unrelated", "[peer 7 #5] 6: secret"}}
	view.replace("[peer 7 #5] ", "[peer 7 #5] 6: [revoked]")
	for _, line := range view.messages {
		if strings.Contains(line, "secret") {
			t.Fatal("revoked content remains displayed")
		}
	}
	if view.messages[1] != "[peer 8 #5] 6: unrelated" {
		t.Fatal("changed another conversation")
	}
}

func TestReceiptUpdatesAreScopedAndDoNotReplaceMessageBodies(t *testing.T) {
	view := chatScreen{draft: []rune("unsent")}
	client := terminal{
		out: view.append, applyMarks: view.updateMarks,
		replace: func(prefix, text string) { view.replace(prefix, text) },
	}
	peer := conversation{peer: 7}
	chat := &clientpb.ConversationState{
		PeerId: 7, OwnRead: &messagepb.ReadState{ReadThrough: 10},
		Messages: []*messagepb.Entry{
			{MsgId: 1, SenderId: 7, Kind: messagepb.Kind_KIND_ENCRYPTED},
			{MsgId: 2, SenderId: 6, Kind: messagepb.Kind_KIND_ENCRYPTED},
			{MsgId: 3, SenderId: 6},
			{MsgId: 4, SenderId: 6, Kind: messagepb.Kind_KIND_MULTI_BLOCK},
		},
	}
	state := &clientpb.RuntimeState{OwnerId: 6, Conversations: []*clientpb.ConversationState{chat}}
	client.refreshTranscript(state)
	for _, entry := range chat.Messages[:3] {
		client.printEntry(peer, entry)
	}
	view.appendMessage("[peer 7 #4] 6 ✓: hello: there\nworld ▌")
	client.printEntry(conversation{peer: 8}, chat.Messages[1])
	client.printEntry(conversation{group: "team"}, chat.Messages[2])
	client.printEntry(peer, chat.Messages[1])
	if !strings.Contains(view.messages[0], "7 🔒:") || !strings.Contains(view.messages[1], "6 🔒 ✓:") {
		t.Fatalf("private or sent marks: %v", view.messages)
	}
	chat.PeerRead = &messagepb.ReadState{ReadThrough: 2, Extra: []*messagepb.ReadRange{{First: 4, Last: 4}}}
	client.refreshTranscript(state)
	for i, want := range []string{"7 🔒:", "6 🔒 ✓✓:", "6 ✓:", "6 ✓✓: hello: there\nworld ▌", "6 🔒 ✓:", "6 ✓:", "6 🔒 ✓✓:"} {
		if !strings.Contains(view.messages[i], want) {
			t.Errorf("row %d = %q, want %q", i, view.messages[i], want)
		}
	}
	chat.PeerRead = nil
	chat.Messages[1].RevokedAtMs = 77
	client.refreshTranscript(state)
	if len(view.messages) != 7 || view.messages[1] != "[peer 7 #2] 6: [revoked]" ||
		view.messages[6] != view.messages[1] || strings.Contains(view.messages[3], "✓✓") || string(view.draft) != "unsent" {
		t.Fatalf("transcript after revoke and loss of shared receipts: %v", view.messages)
	}
}
