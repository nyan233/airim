// airim-tui is a terminal client for AirIM.
package main

import (
	"bufio"
	"context"
	"crypto/rand"
	"errors"
	"flag"
	"fmt"
	"os"
	"os/signal"
	"strconv"
	"strings"
	"syscall"
	"time"
	"unicode"

	"github.com/nyan233/airim/client/core"
	"github.com/nyan233/airim/client/internal/statefile"
	clientpb "github.com/nyan233/airim/client/pb"
	botpb "github.com/nyan233/airim/client/pb/bot"
	grouppb "github.com/nyan233/airim/client/pb/group"
	messagepb "github.com/nyan233/airim/client/pb/message"
	"github.com/nyan233/airim/client/version"
	"golang.org/x/term"
	"google.golang.org/protobuf/proto"
)

const commands = `/register ACCOUNT PASSWORD INVITATION_CODE [NAME]    /login ACCOUNT PASSWORD    /logout    /me
/find NAME    /more    /profile RESULT_NUMBER    /apply
/qr NEW.png    /refreshqr NEW.png    /scan IMAGE.png
/requests    /view USER_ID    /accept USER_ID VERSION    /decline USER_ID VERSION
/contacts    /peer USER_ID    /share CONTACT_ID    /confirm    /card MESSAGE_ID
/remove USER_ID    /block USER_ID    /unblock USER_ID
/name NAME    /signature [TEXT]    /remark USER_ID [TEXT]    /label USER_ID [TEXT]
/avatar PNG_OR_GIF    /send FILE    /save MESSAGE_ID NEW_FILE
/tl help    /tl feed    /tl inbox    /tl text TEXT
/newgroup NAME    /invite USER_ID    /group GROUP_ID
In groups, enter @ or @?NAME to list members, then use the printed @{ID} in a message.
/bots [SEARCH]    /mybots [group]    /bot-use USERNAME [group]
/bot-add ID MODE [send] [group]    /bot-invite CODE [MODE] [send] [group]
/bot-mode MODE [send]    /bot-remove    /at TEXT    /stop MESSAGE_ID
/bot-menu    /bot-run NAME [ARGS]    /bot-click VALUE    MODE = none | mention | all
/revoke MESSAGE_ID    /history    /sync    /help    /quit
Enter a message on its own line to send it to the selected chat.`

type conversation struct {
	peer  int64
	group string
}

func (c conversation) String() string {
	if c.group != "" {
		return "group " + c.group
	}
	return fmt.Sprintf("peer %d", c.peer)
}

type terminal struct {
	choices    mentionChoices
	startupBot string
	bot        *botpb.Installation
	stream     func(string, string)
	timeline   timelineCLI
	upload     pendingFile
	discovery  discovery
	runtime    *core.Runtime
	chat       conversation
	out        func(string)
	status     func(string)
	replace    func(string, string)
	applyMarks func(map[string]string)
	owner      int64
	peerReads  map[int64]*messagepb.ReadState
	sent       [128]sentMessage
	next       int
	online     bool
}

type sentMessage struct {
	chat conversation
	id   int64
}

type input struct {
	line string
	err  error
}

func main() {
	url := flag.String("gateway", "http://127.0.0.1:8080", "gateway base URL")
	state := flag.String("state", ".airim-tui.pb", "protobuf state file (empty for temporary state)")
	startupBot := flag.String("bot", "", "open an installed private bot by username after restoring the session")
	showVersion := flag.Bool("version", false, "print version and exit")
	flag.Parse()
	if *showVersion {
		fmt.Println(version.String())
		return
	}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	if err := run(ctx, *url, *state, *startupBot); err != nil {
		fmt.Fprintln(os.Stderr, "airim:", visible(err.Error()))
		os.Exit(1)
	}
}

func run(ctx context.Context, url, path, startupBot string) (err error) {
	gateway, err := core.NewGateway(url)
	if err != nil {
		return err
	}
	opts, err := statefile.Open(path)
	if err != nil {
		return err
	}
	runtime, err := core.NewRuntime(gateway, opts)
	if err != nil {
		return err
	}
	runtime.Start(ctx)
	defer func() { err = errors.Join(err, runtime.Close()) }()
	client := terminal{runtime: runtime, startupBot: startupBot}
	if term.IsTerminal(int(os.Stdin.Fd())) && term.IsTerminal(int(os.Stdout.Fd())) {
		return runScreen(ctx, &client)
	}
	client.out = func(line string) { fmt.Println(line) }
	return client.loop(ctx, scanInput(ctx))
}

func scanInput(ctx context.Context) <-chan input {
	lines := make(chan input)
	go func() {
		defer close(lines)
		scanner := bufio.NewScanner(os.Stdin)
		scanner.Buffer(make([]byte, 4096), 1024*1024)
		for scanner.Scan() {
			select {
			case lines <- input{line: scanner.Text()}:
			case <-ctx.Done():
				return
			}
		}
		if err := scanner.Err(); err != nil {
			select {
			case lines <- input{err: err}:
			case <-ctx.Done():
			}
		}
	}()
	return lines
}

func (t *terminal) loop(ctx context.Context, lines <-chan input) error {
	t.out(commands)
	if t.runtime.Snapshot().GetSession() != nil {
		t.me()
		if t.startupBot != "" {
			op, cancel := context.WithTimeout(ctx, 10*time.Second)
			if err := t.botCommand(op, "/bot-use", t.startupBot); err != nil {
				t.out(visible(err.Error()))
			}
			cancel()
		}
	}
	t.updateStatus()
	for {
		select {
		case <-ctx.Done():
			return nil
		case event, open := <-t.runtime.Events():
			if !open {
				return nil
			}
			t.event(event)
		case next, open := <-lines:
			if !open {
				return nil
			}
			if next.err != nil {
				return next.err
			}
			line := strings.TrimSpace(next.line)
			if line == "" {
				continue
			}
			if line == "/quit" {
				return nil
			}
			limit := 30 * time.Second
			cmd, _, _ := strings.Cut(line, " ")
			if cmd == "/send" || cmd == "/save" || cmd == "/avatar" || cmd == "/tl" {
				limit = 15 * time.Minute
			}
			op, cancel := context.WithTimeout(ctx, limit)
			err := t.handle(op, line)
			cancel()
			if err != nil {
				t.out(visible(err.Error()))
			}
			t.updateStatus()
		}
	}
}

func (t *terminal) handle(ctx context.Context, line string) error {
	if !strings.HasPrefix(line, "/") {
		if t.chat == (conversation{}) {
			return errors.New("select a chat with /peer USER_ID or /group GROUP_ID")
		}
		if t.chat.group != "" && (line == "@" || strings.HasPrefix(line, "@?")) {
			return t.findMentions(ctx, strings.TrimPrefix(strings.TrimPrefix(line, "@"), "?"))
		}
		request := &messagepb.SendRequest{
			PeerId: t.chat.peer, GroupId: t.chat.group,
			Kind:    messagepb.Kind_KIND_TEXT,
			Content: &messagepb.MessageContent{Body: &messagepb.MessageContent_Text{Text: &messagepb.TextContent{Text: line}}},
		}
		t.bindMentions(request, line)
		entry, err := t.runtime.SendMessage(ctx, request)
		if err != nil {
			return err
		}
		t.recordSent(entry)
		return nil
	}
	command, arg, _ := strings.Cut(line, " ")
	arg = strings.TrimSpace(arg)
	switch command {
	case "/bots", "/mybots", "/bot-use", "/bot-add", "/bot-invite", "/bot-mode", "/bot-remove", "/at", "/stop", "/bot-menu", "/bot-run", "/bot-click":
		return t.botCommand(ctx, command, arg)
	case "/send", "/save", "/avatar":
		return t.fileCommand(ctx, command, arg)
	case "/tl":
		return t.timelineCommand(ctx, arg)
	case "/help":
		t.out(commands)
	case "/me":
		t.me()
	case "/login", "/register":
		return t.authenticate(ctx, command, arg)
	case "/logout":
		if err := t.runtime.Logout(ctx); err != nil {
			return err
		}
		t.bot = nil
		t.chat = conversation{}
		t.discovery = discovery{}
		t.timeline = timelineCLI{}
		t.upload = pendingFile{}
		t.owner, t.peerReads = 0, nil
		t.out("Signed out.")
	case "/view", "/name", "/signature", "/remark", "/label", "/find", "/more", "/profile", "/apply", "/qr", "/refreshqr", "/scan", "/requests", "/accept", "/decline", "/contacts", "/share", "/confirm", "/card", "/remove", "/block", "/unblock":
		return t.contactCommand(ctx, command, arg)
	case "/peer", "/invite":
		id, err := strconv.ParseInt(arg, 10, 64)
		if err != nil || id <= 0 {
			return fmt.Errorf("usage: %s USER_ID", command)
		}
		return t.userCommand(ctx, command, id)
	case "/group":
		if arg == "" {
			return errors.New("usage: /group GROUP_ID")
		}
		result, err := t.runtime.Invoke(ctx, &grouppb.GroupRequest{GroupId: arg}, "group/Get")
		if err != nil {
			return err
		}
		t.selectGroup(result.(*grouppb.GroupResponse).GetGroup())
	case "/newgroup":
		return t.newGroup(ctx, arg)
	case "/revoke":
		id, err := strconv.ParseInt(arg, 10, 64)
		if err != nil || id <= 0 {
			return errors.New("usage: /revoke MESSAGE_ID")
		}
		if t.chat == (conversation{}) {
			return errors.New("select a chat with /peer USER_ID or /group GROUP_ID")
		}
		_, err = t.runtime.RevokeMessage(ctx, &messagepb.MessageRequest{PeerId: t.chat.peer, GroupId: t.chat.group, MsgId: id})
		return err
	case "/history":
		return t.history(ctx)
	case "/sync":
		if err := t.runtime.Sync(ctx); err != nil {
			return err
		}
		if err := t.runtime.RefreshContacts(ctx); err != nil {
			return err
		}
		t.showGreetings(t.runtime.Snapshot())
		t.out("Sync complete.")
	default:
		return fmt.Errorf("unknown command %q. Use /help for commands", command)
	}
	return nil
}

func (t *terminal) authenticate(ctx context.Context, command, arg string) error {
	fields := strings.Fields(arg)
	var err error
	if command == "/register" {
		if len(fields) < 3 {
			return errors.New("usage: /register ACCOUNT PASSWORD INVITATION_CODE [NAME]")
		}
		err = t.runtime.Register(ctx, fields[0], fields[1], strings.Join(fields[3:], " "), strings.ToLower(fields[2]))
	} else {
		if len(fields) != 2 {
			return errors.New("usage: /login ACCOUNT PASSWORD")
		}
		err = t.runtime.Login(ctx, fields[0], fields[1])
	}
	if err == nil {
		t.bot = nil
		t.chat = conversation{}
		t.discovery = discovery{}
		t.timeline = timelineCLI{}
		t.upload = pendingFile{}
		clear(t.sent[:])
		t.me()
	}
	return err
}

func (t *terminal) me() {
	state := t.runtime.Snapshot()
	t.refreshReceipts(state)
	profile := state.GetSession().GetProfile()
	if profile == nil {
		t.out("Use /login or /register to start a session.")
		return
	}
	t.out(fmt.Sprintf("Signed in as %s (user ID %d).", visible(profile.GetName()), profile.GetId()))
}

func (t *terminal) userCommand(ctx context.Context, command string, id int64) error {
	switch command {
	case "/peer":
		if err := t.runtime.OpenPrivateChat(ctx, id); err != nil {
			return err
		}
		t.discovery.share = 0
		t.bot = nil
		t.chat = conversation{peer: id}
		t.out(fmt.Sprintf("Selected %s.", t.chat))
	case "/invite":
		if t.chat.group == "" {
			return errors.New("select a group before inviting a user")
		}
		_, err := t.runtime.Invoke(ctx, &grouppb.MemberRequest{GroupId: t.chat.group, UserId: id}, "group/AddMember")
		if err != nil {
			return err
		}
		t.out(fmt.Sprintf("Added user %d to %s.", id, visible(t.chat.String())))
	}
	return nil
}

func (t *terminal) newGroup(ctx context.Context, name string) error {
	if name == "" {
		return errors.New("usage: /newgroup NAME")
	}
	var id [16]byte
	if _, err := rand.Read(id[:]); err != nil {
		return err
	}
	request := &grouppb.CreateRequest{Name: name, RequestId: fmt.Sprintf("%x", id)}
	result, err := t.runtime.Invoke(ctx, request, "group/Create")
	if err != nil {
		return err
	}
	t.selectGroup(result.(*grouppb.GroupResponse).GetGroup())
	return nil
}

func (t *terminal) selectGroup(group *grouppb.Group) {
	t.discovery.share = 0
	t.bot = nil
	t.chat = conversation{group: group.GetGroupId()}
	t.out(fmt.Sprintf("Selected group %s (%s).", visible(group.GetName()), visible(t.chat.group)))
}

func (t *terminal) history(ctx context.Context) error {
	if t.chat == (conversation{}) {
		return errors.New("select a chat with /peer USER_ID or /group GROUP_ID")
	}
	snapshot := t.runtime.Snapshot()
	t.refreshReceipts(snapshot)
	for _, state := range snapshot.GetConversations() {
		if state.GetPeerId() == t.chat.peer && state.GetGroupId() == t.chat.group && len(state.GetMessages()) > 0 {
			for _, entry := range state.GetMessages() {
				if entry.GetKind() == messagepb.Kind_KIND_MULTI_BLOCK && entry.RevokedAtMs == 0 {
					blocks := core.MessageBlocks(state, entry.MsgId)
					if len(blocks) == 0 || blocks[len(blocks)-1].Type != "end" {
						var err error
						if blocks, err = t.runtime.ReadBlocks(ctx, t.chat.peer, t.chat.group, entry.MsgId); err != nil {
							return err
						}
					}
					t.printStream(t.chat, entry, blocks)
					continue
				}
				t.printEntry(t.chat, entry)
			}
			return nil
		}
	}
	request := &messagepb.HistoryRequest{PeerId: t.chat.peer, GroupId: t.chat.group, Limit: 50}
	result, err := t.runtime.Invoke(ctx, request, "message/History")
	if err != nil {
		return err
	}
	entries := result.(*messagepb.PageResponse).GetMessages()
	if len(entries) == 0 {
		t.out("No messages.")
	}
	for i := len(entries) - 1; i >= 0; i-- {
		if entry := entries[i]; entry.Kind == messagepb.Kind_KIND_MULTI_BLOCK && entry.RevokedAtMs == 0 {
			blocks, err := t.runtime.ReadBlocks(ctx, t.chat.peer, t.chat.group, entry.MsgId)
			if err != nil {
				return err
			}
			t.printStream(t.chat, entry, blocks)
		} else {
			t.printEntry(t.chat, entries[i])
		}
	}
	return nil
}

func (t *terminal) event(event *clientpb.RuntimeEvent) {
	switch event.GetKind() {
	case clientpb.EventKind_MESSAGE_NEW, clientpb.EventKind_MESSAGE_REVOKED, clientpb.EventKind_MESSAGE_BLOCK_WRITTEN:
		if entry := event.GetMessage(); entry != nil {
			chat := conversation{peer: event.GetPeerId(), group: event.GetGroupId()}
			if event.GetKind() == clientpb.EventKind_MESSAGE_NEW {
				for _, sent := range t.sent {
					if sent == (sentMessage{chat: chat, id: entry.GetMsgId()}) {
						return
					}
				}
			}
			if entry.Kind == messagepb.Kind_KIND_MULTI_BLOCK && entry.RevokedAtMs == 0 {
				t.printStream(chat, entry, event.Blocks)
			} else {
				t.printEntry(chat, entry)
			}
		}
	case clientpb.EventKind_TIMELINE_CHANGED:
		t.updateStatus()
	case clientpb.EventKind_MESSAGE_PEER_READ:
		t.refreshReceipts(t.runtime.Snapshot())
	case clientpb.EventKind_ERROR:
		t.out("airim: " + visible(event.GetDetail()))
	case clientpb.EventKind_CONNECTED, clientpb.EventKind_DISCONNECTED, clientpb.EventKind_STATE:
		if event.GetKind() != clientpb.EventKind_STATE {
			t.online = event.GetKind() == clientpb.EventKind_CONNECTED
		}
		if event.GetKind() == clientpb.EventKind_STATE {
			state := t.runtime.Snapshot()
			t.showGreetings(state)
			t.refreshTranscript(state)
		}
		t.updateStatus()
	}
}

func (t *terminal) updateStatus() {
	if t.status == nil {
		return
	}
	account := "Signed out"
	state := t.runtime.Snapshot()
	if profile := state.GetSession().GetProfile(); profile != nil {
		account = fmt.Sprintf("%s (%d) · reconnecting", visible(profile.GetName()), profile.GetId())
		if t.online {
			account = fmt.Sprintf("%s (%d) · online", visible(profile.GetName()), profile.GetId())
		}
	}
	incoming := 0
	for _, c := range state.Applications {
		if c.RequestedBy == c.PeerId {
			incoming++
		}
	}
	if incoming > 0 {
		account += fmt.Sprintf(" · %d requests", incoming)
	}
	if n := state.GetTimeline().GetUnreadCount(); n > 0 {
		account += fmt.Sprintf(" · Moments %d", n)
	}
	chat := "No chat selected"
	if t.chat != (conversation{}) {
		chat = visible(t.chat.String())
	}
	t.status(" AirIM  |  " + account + "  |  " + chat)
}

func readByPeer(read *messagepb.ReadState, id int64) bool {
	if id <= 0 || read == nil {
		return false
	}
	if id <= read.ReadThrough {
		return true
	}
	for _, span := range read.Extra {
		if id >= span.GetFirst() && id <= span.GetLast() {
			return true
		}
	}
	return false
}

func (t *terminal) refreshTranscript(state *clientpb.RuntimeState) {
	t.refreshReceipts(state)
	if t.replace == nil {
		return
	}
	for _, chat := range state.Conversations {
		c := conversation{peer: chat.PeerId, group: chat.GroupId}
		for _, entry := range chat.Messages {
			if entry.RevokedAtMs != 0 {
				t.replace(c.prefix(entry), t.entryLine(c, entry))
			}
		}
	}
}

// Keep only receipt cursors. A history page should not clone the entire
// runtime snapshot once per message.
func (t *terminal) refreshReceipts(state *clientpb.RuntimeState) {
	previous, owner := t.peerReads, t.owner
	t.owner, t.peerReads = state.OwnerId, make(map[int64]*messagepb.ReadState)
	changes := make(map[string]string)
	for _, chat := range state.Conversations {
		if chat.GroupId != "" {
			continue
		}
		c := conversation{peer: chat.PeerId}
		if chat.PeerRead != nil {
			t.peerReads[chat.PeerId] = chat.PeerRead
		}
		old := previous[chat.PeerId]
		if t.applyMarks == nil || owner != t.owner || proto.Equal(old, chat.PeerRead) {
			continue
		}
		for _, entry := range chat.Messages {
			if entry.RevokedAtMs != 0 || entry.SenderId != t.owner {
				continue
			}
			if readByPeer(old, entry.MsgId) != readByPeer(chat.PeerRead, entry.MsgId) {
				changes[t.entryHeader(c, entry, old)] = t.entryHeader(c, entry, chat.PeerRead)
			}
		}
	}
	if len(changes) > 0 {
		t.applyMarks(changes)
	}
}

func (c conversation) prefix(entry *messagepb.Entry) string {
	return fmt.Sprintf("[%s #%d] ", visible(c.String()), entry.MsgId)
}

func (t *terminal) entryHeader(chat conversation, entry *messagepb.Entry, read *messagepb.ReadState) string {
	header := fmt.Sprintf("%s%d", chat.prefix(entry), entry.SenderId)
	if entry.RevokedAtMs != 0 {
		return header
	}
	if entry.Kind == messagepb.Kind_KIND_ENCRYPTED {
		header += " 🔒"
	}
	if t.owner != 0 && entry.SenderId == t.owner && entry.MsgId > 0 {
		header += " ✓"
		if chat.group == "" && readByPeer(read, entry.MsgId) {
			header += "✓"
		}
	}
	return header
}

func (t *terminal) entryLine(chat conversation, entry *messagepb.Entry) string {
	content := entry.GetKind().String()
	if text := entry.GetContent().GetText(); text != nil {
		content = text.GetText()
	}
	if rich := entry.GetContent().GetRichText(); rich != nil {
		var plain strings.Builder
		for _, node := range rich.Nodes {
			plain.WriteString(node.Text)
		}
		content = plain.String()
		if chat.group != "" && t.owner > 0 && entry.SenderId != t.owner && rich.MentionRevision > 0 {
			for _, n := range rich.Nodes {
				if n.MentionUserId == t.owner {
					content = "[@me] " + content
					break
				}
			}
		}
	}
	if card := entry.GetContent().GetContactCard(); card != nil {
		content = "[个人名片] " + card.UserName
		if card.UserSign != "" {
			content += " · " + card.UserSign
		}
	}
	if entry.GetContent().GetMedia() != nil {
		content = fmt.Sprintf("[%s] /save %d NEW_FILE", strings.TrimPrefix(entry.Kind.String(), "KIND_"), entry.MsgId)
	}
	if entry.GetKind() == messagepb.Kind_KIND_ENCRYPTED {
		content = "[Open on a receiving device]"
	}
	if entry.GetRevokedAtMs() != 0 {
		content = "[revoked]"
	}
	return t.entryHeader(chat, entry, t.peerReads[chat.peer]) + ": " + visible(content)
}

func (t *terminal) printEntry(chat conversation, entry *messagepb.Entry) {
	line := t.entryLine(chat, entry)
	if entry.GetRevokedAtMs() > 0 && t.replace != nil {
		t.replace(chat.prefix(entry), line)
	}
	t.out(line)
}

func visible(value string) string {
	return strings.Map(func(r rune) rune {
		if unicode.IsControl(r) {
			return ' '
		}
		return r
	}, value)
}
