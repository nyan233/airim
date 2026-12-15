package main

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"strconv"
	"strings"

	bot "github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
)

func botRequestID() string { return rand.Text() }
func botMode(value string) (bot.ReceiveMode, error) {
	switch strings.ToLower(value) {
	case "none":
		return bot.ReceiveMode_NONE, nil
	case "mention":
		return bot.ReceiveMode_MENTION, nil
	case "all":
		return bot.ReceiveMode_ALL, nil
	}
	return 0, errors.New("choose a receive mode: none, mention or all")
}

func (t *terminal) botCommand(ctx context.Context, command, arg string) error {
	fields := strings.Fields(arg)
	switch command {
	case "/bots":
		result, err := t.runtime.Invoke(ctx, &bot.MarketRequest{Query: arg}, "bot/ListMarket")
		if err != nil {
			return err
		}
		list := result.(*bot.BotsResponse).Bots
		if len(list) == 0 {
			t.out("No public bots found.")
		}
		for _, v := range list {
			t.showBot(v)
		}
		return nil
	case "/mybots", "/bot-use":
		group := ""
		if len(fields) > 0 && fields[len(fields)-1] == "group" {
			group = t.chat.group
			if group == "" {
				return errors.New("select /group GROUP_ID first")
			}
			fields = fields[:len(fields)-1]
		}
		result, err := t.runtime.Invoke(ctx, &bot.InstallRequest{GroupId: group}, "bot/ListInstallations")
		if err != nil {
			return err
		}
		list := result.(*bot.InstallationsResponse).Installations
		if command == "/bot-use" {
			if len(fields) != 1 {
				return errors.New("usage: /bot-use USERNAME [group]")
			}
			for _, i := range list {
				if i.Bot.Username == strings.TrimPrefix(fields[0], "@") || i.Bot.BotId == fields[0] {
					t.selectBot(i)
					return nil
				}
			}
			return errors.New("bot is not installed here")
		}
		if len(list) == 0 {
			t.out("No installed bots.")
		}
		for _, i := range list {
			t.showInstallation(i)
		}
		return nil
	case "/bot-add", "/bot-invite", "/bot-mode":
		req := &bot.InstallRequest{RequestId: botRequestID()}
		method := "bot/InstallBot"
		if command == "/bot-mode" {
			if t.bot == nil {
				return errors.New("select /bot-use USERNAME [group] first")
			}
			req.InstallationId = t.bot.InstallationId
			method = "bot/UpdatePermissions"
		} else {
			if len(fields) == 0 {
				return errors.New("provide a bot ID or invitation code")
			}
			if command == "/bot-add" {
				req.BotId = fields[0]
			} else {
				req.InvitationCode = fields[0]
			}
			fields = fields[1:]
			if len(fields) > 0 && fields[len(fields)-1] == "group" {
				if t.chat.group == "" {
					return errors.New("select /group GROUP_ID first")
				}
				req.GroupId = t.chat.group
				fields = fields[:len(fields)-1]
			}
			if len(fields) == 0 {
				if command == "/bot-invite" {
					v, err := t.runtime.Invoke(ctx, req, "bot/PreviewInvitation")
					if err != nil {
						return err
					}
					t.showBot(v.(*bot.BotResponse).Bot)
				} else {
					v, err := t.runtime.Invoke(ctx, &bot.ManageRequest{BotId: req.BotId}, "bot/GetBot")
					if err != nil {
						return err
					}
					t.showBot(v.(*bot.BotResponse).Bot)
				}
				t.out("Add a receive mode to confirm installation. Use none, mention or all.")
				return nil
			}
		}
		if len(fields) < 1 || len(fields) > 2 || len(fields) == 2 && fields[1] != "send" {
			return errors.New("choose none, mention or all, optionally followed by send")
		}
		mode, err := botMode(fields[0])
		if err != nil {
			return err
		}
		req.ReceiveMode = mode
		req.CanSendMessage = len(fields) == 2
		res, err := t.runtime.Invoke(ctx, req, method)
		if err != nil {
			return err
		}
		t.selectBot(res.(*bot.InstallationResponse).Installation)
		return nil
	case "/stop":
		id, err := strconv.ParseInt(arg, 10, 64)
		if err != nil || id <= 0 {
			return errors.New("usage: /stop MESSAGE_ID")
		}
		_, err = t.runtime.Invoke(ctx, &msg.MessageRequest{PeerId: t.chat.peer, GroupId: t.chat.group, MsgId: id}, "message/CancelStream")
		return err
	}
	i := t.bot
	if i == nil || i.GroupId != t.chat.group || i.GroupId == "" && i.PeerId != t.chat.peer {
		return errors.New("select /bot-use USERNAME [group] first")
	}
	req := &bot.InteractionRequest{InstallationId: i.InstallationId, RequestId: botRequestID()}
	switch command {
	case "/bot-remove":
		_, err := t.runtime.Invoke(ctx, &bot.InstallRequest{InstallationId: i.InstallationId}, "bot/RemoveBot")
		if err == nil {
			t.bot = nil
			if i.GroupId == "" {
				t.chat = conversation{}
			}
			t.out("Bot removed.")
		}
		return err
	case "/bot-menu":
		res, err := t.runtime.Invoke(ctx, req, "bot/GetInteractions")
		if err != nil {
			return err
		}
		options := res.(*bot.MenuResponse)
		if len(options.Commands)+len(options.Menu) == 0 {
			t.out("No commands or buttons.")
		}
		for _, c := range options.Commands {
			t.out(visible("/bot-run " + c.Name + "   " + c.Description))
		}
		for _, b := range options.Menu {
			t.out(visible("/bot-click " + b.Value + "   " + b.Title))
		}
		return nil
	case "/bot-run", "/bot-click":
		method := "bot/InvokeCommand"
		req.Name, req.Arguments, _ = strings.Cut(arg, " ")
		if command == "/bot-click" {
			method = "bot/InvokeCallback"
			req.Name = arg
			req.Arguments = ""
		}
		_, err := t.runtime.Invoke(ctx, req, method)
		return err
	case "/at":
		if arg == "" {
			return errors.New("usage: /at TEXT")
		}
		nodes := []*msg.RichTextNode{{Text: "@" + i.Bot.Username, MentionUserId: i.PeerId}, {Text: " " + arg}}
		entry, err := t.runtime.SendMessage(ctx, &msg.SendRequest{
			PeerId:  t.chat.peer,
			GroupId: t.chat.group,
			Kind:    msg.Kind_KIND_RICH_TEXT,
			Content: &msg.MessageContent{Body: &msg.MessageContent_RichText{RichText: &msg.RichTextContent{Nodes: nodes}}},
		})
		if err != nil {
			return err
		}
		t.recordSent(entry)
		return nil
	}
	return errors.New("unknown bot command")
}

func (t *terminal) showBot(b *bot.Bot) {
	t.out(visible(fmt.Sprintf("%s @%s · %s · %s", b.Name, b.Username, b.Merchant, b.Description)))
	t.out(fmt.Sprintf("  %s  all=%t  send=%t", b.BotId, b.CanReadAll, b.CanSendMessage))
}

func (t *terminal) showInstallation(i *bot.Installation) {
	t.out(visible(fmt.Sprintf("@%s · %s · %s · active send=%t · disabled=%t", i.Bot.Username, i.Bot.Name, i.ReceiveMode, i.CanSendMessage, i.Bot.Disabled)))
}

func (t *terminal) selectBot(i *bot.Installation) {
	t.bot = i
	t.chat = conversation{group: i.GroupId}
	if i.GroupId == "" {
		t.chat.peer = i.PeerId
	}
	t.showInstallation(i)
	t.out("Selected " + visible(t.chat.String()) + ". Use /at TEXT or /bot-menu.")
}

func (t *terminal) recordSent(entry *msg.Entry) {
	t.sent[t.next] = sentMessage{chat: t.chat, id: entry.MsgId}
	t.next = (t.next + 1) % len(t.sent)
	t.printEntry(t.chat, entry)
}

func blockText(blocks []*msg.Block) string {
	var text strings.Builder
	for _, b := range blocks {
		if b.Type == "end" {
			return text.String()
		}
		switch {
		case b.Content.GetText() != nil:
			text.WriteString(b.Content.GetText().Text)
		case b.Content.GetLink() != nil:
			text.WriteString(b.Content.GetLink().Title + " " + b.Content.GetLink().Url)
		case b.Content.GetMedia() != nil:
			media := b.Content.GetMedia()
			fmt.Fprintf(&text, "[%s %s %s]", strings.TrimPrefix(b.Kind.String(), "KIND_"), media.Caption, media.ResourceId)
		}
	}
	text.WriteString(" ▌")
	return text.String()
}

func (t *terminal) printStream(chat conversation, entry *msg.Entry, blocks []*msg.Block) {
	prefix := fmt.Sprintf("[%s #%d] ", visible(chat.String()), entry.MsgId)
	lines := strings.Split(blockText(blocks), "\n")
	for j, line := range lines {
		lines[j] = visible(line)
	}
	value := fmt.Sprintf("%s%d: %s", prefix, entry.SenderId, strings.Join(lines, "\n"))
	if t.stream != nil {
		t.stream(prefix, value)
	} else {
		t.out(value)
	}
}
