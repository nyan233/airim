package main

import (
	"context"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"time"

	"github.com/nyan233/airim/client/core"
	clientpb "github.com/nyan233/airim/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

type discovery struct {
	owner            int64
	query, cursor    string
	results          []*userpb.Profile
	preview          int64
	share, recipient int64
	shown            map[int64]int64
}

func profileText(p *userpb.Profile) string {
	parts := []string{p.GetName()}
	if p.GetSignature() != "" {
		parts = append(parts, p.Signature)
	}
	if p.GetAvatarUrl() != "" {
		parts = append(parts, p.AvatarUrl)
	}
	for _, v := range []string{p.GetGender(), p.GetMood()} {
		if v != "" {
			parts = append(parts, v)
		}
	}
	return visible(strings.Join(parts, " · "))
}

func (t *terminal) previewContact(ctx context.Context, peer int64) error {
	t.discovery.preview = 0
	p, c, err := t.runtime.ContactProfile(ctx, t.discovery.owner, peer)
	if err != nil {
		return err
	}
	t.out(profileText(p))
	if c.GetRemark() != "" {
		t.out("Remark · " + visible(c.Remark))
	}
	switch {
	case peer == t.discovery.owner:
		t.out("Your profile.")
	case c.State == contactpb.State_STATE_ACCEPTED:
		t.out(fmt.Sprintf("Contact · /peer %d", peer))
	case c.State == contactpb.State_STATE_PENDING:
		t.printRequest(c)
	default:
		t.discovery.preview = peer
		t.out("Use /apply to confirm this contact request.")
	}
	return nil
}

func (t *terminal) printRequest(c *contactpb.Contact) {
	direction := "Outgoing"
	if c.RequestedBy == c.PeerId {
		direction = "Incoming"
	}
	t.out(fmt.Sprintf("%s %d v%d · expires %s", direction, c.PeerId, c.ApplicationVersion, time.UnixMilli(c.ExpiresAtMs).Format(time.RFC3339)))
}

func (t *terminal) contactCommand(ctx context.Context, cmd, arg string) error {
	state := t.runtime.Snapshot()
	if state.OwnerId == 0 {
		return core.ErrNoSession
	}
	d := &t.discovery
	if d.owner != state.OwnerId {
		*d = discovery{owner: state.OwnerId}
	}
	if cmd != "/confirm" {
		d.share = 0
	}
	id, parseErr := strconv.ParseInt(arg, 10, 64)
	if parseErr != nil {
		id = 0
	}
	switch cmd {
	case "/name", "/signature":
		req := &userpb.UpdateProfileRequest{}
		if cmd == "/name" {
			req.Name = &arg
		} else {
			req.Signature = &arg
		}
		result, err := t.runtime.Invoke(ctx, req, "user/UpdateProfile")
		if err != nil {
			return err
		}
		t.out(profileText(result.(*userpb.ProfileResponse).Profile))
	case "/remark", "/label":
		raw, text, _ := strings.Cut(arg, " ")
		peer, err := strconv.ParseInt(raw, 10, 64)
		if err != nil || peer <= 0 {
			return errors.New("provide a contact ID and optional text")
		}
		req := &contactpb.UpdateRequest{PeerId: peer}
		if cmd == "/remark" {
			req.Remark = &text
		} else {
			req.Label = &text
		}
		if _, err := t.runtime.Invoke(ctx, req, "contact/Update"); err != nil {
			return err
		}
		t.out("Updated.")
		return t.runtime.RefreshContacts(ctx)
	case "/find", "/more":
		if cmd == "/find" {
			d.query, d.cursor = arg, ""
		} else if d.cursor == "" {
			return errors.New("no next page")
		}
		d.preview, d.results = 0, nil
		page, err := t.runtime.SearchProfiles(ctx, d.query, d.cursor)
		if err != nil {
			return err
		}
		d.cursor, d.results = page.NextCursor, page.Profiles
		if len(d.results) == 0 {
			t.out("No matching names.")
		}
		for i, p := range d.results {
			t.out(fmt.Sprintf("%d. %s", i+1, profileText(p)))
		}
		if d.cursor != "" {
			t.out("/more for next page")
		}
	case "/view":
		d.preview = 0
		for _, list := range [][]*contactpb.Contact{state.Contacts, state.Applications} {
			for _, c := range list {
				if c.PeerId == id {
					return t.previewContact(ctx, id)
				}
			}
		}
		return errors.New("use /view with a user from /contacts or /requests")
	case "/profile":
		d.preview = 0
		if id < 1 || id > int64(len(d.results)) {
			return errors.New("use /profile RESULT_NUMBER after /find")
		}
		return t.previewContact(ctx, d.results[id-1].Id)
	case "/qr", "/refreshqr":
		if arg == "" {
			return errors.New("provide a new PNG file path")
		}
		return t.writeQR(ctx, arg, cmd == "/refreshqr")
	case "/scan":
		d.preview = 0
		data, err := readQR(arg)
		if err != nil {
			return err
		}
		p, err := t.runtime.ResolveContactQR(ctx, data)
		if err != nil {
			return err
		}
		return t.previewContact(ctx, p.Id)
	case "/apply":
		if arg != "" || d.preview == 0 {
			return errors.New("preview a profile first, then use /apply without an ID")
		}
		peer := d.preview
		if _, err := t.runtime.ApplyContact(ctx, d.owner, peer); err != nil {
			return err
		}
		d.preview = 0
		if err := t.runtime.RefreshContacts(ctx); err != nil {
			return err
		}
		return t.previewContact(ctx, peer)
	case "/accept", "/decline":
		fields := strings.Fields(arg)
		if len(fields) != 2 {
			return errors.New("use /accept or /decline with USER_ID VERSION from /requests")
		}
		peer, peerErr := strconv.ParseInt(fields[0], 10, 64)
		version, versionErr := strconv.ParseInt(strings.TrimPrefix(fields[1], "v"), 10, 64)
		if peerErr != nil || versionErr != nil || peer <= 0 || version <= 0 {
			return errors.New("invalid request or version")
		}
		res, err := t.runtime.Invoke(ctx, &contactpb.RespondRequest{PeerId: peer, ApplicationVersion: version, Accept: cmd == "/accept"}, "contact/Respond")
		if err != nil {
			return err
		}
		t.out(res.(*contactpb.ContactResponse).Contact.State.String())
		return t.runtime.RefreshContacts(ctx)
	case "/contacts", "/requests":
		if err := t.runtime.RefreshContacts(ctx); err != nil {
			return err
		}
		snapshot := t.runtime.Snapshot()
		t.showGreetings(snapshot)
		if cmd == "/requests" {
			t.out(fmt.Sprintf("%d pending", len(snapshot.Applications)))
			for _, c := range snapshot.Applications {
				t.printRequest(c)
			}
		} else {
			t.out(fmt.Sprintf("%d contacts", len(snapshot.Contacts)))
			for _, c := range snapshot.Contacts {
				res, err := t.runtime.Invoke(ctx, &userpb.GetProfileRequest{UserId: c.PeerId}, "user/GetProfile")
				if err != nil {
					return err
				}
				t.out(fmt.Sprintf("%d. %s %s %s", c.PeerId, profileText(res.(*userpb.ProfileResponse).Profile), visible(c.Remark), visible(c.Label)))
			}
		}
	case "/block", "/unblock", "/remove":
		if id <= 0 {
			return errors.New("provide a user ID")
		}
		var err error
		if cmd == "/remove" {
			_, err = t.runtime.Invoke(ctx, &contactpb.PeerRequest{PeerId: id}, "contact/Remove")
		} else {
			blocked := cmd == "/block"
			_, err = t.runtime.Invoke(ctx, &userpb.SetConversationPreferencesRequest{PeerId: id, Blocked: &blocked}, "user/SetConversationPreferences")
		}
		if err != nil {
			return err
		}
		t.out("Updated.")
		return t.runtime.RefreshContacts(ctx)
	case "/card":
		d.preview = 0
		if t.chat.peer == 0 || id <= 0 || id == 1<<63-1 {
			return errors.New("use /card MESSAGE_ID in a private chat")
		}
		res, err := t.runtime.Invoke(ctx, &messagepb.HistoryRequest{PeerId: t.chat.peer, BeforeMsgId: id + 1, Limit: 1}, "message/History")
		if err != nil {
			return err
		}
		rows := res.(*messagepb.PageResponse).Messages
		if len(rows) != 1 || rows[0].MsgId != id || rows[0].RevokedAtMs != 0 || rows[0].GetContent().GetContactCard() == nil {
			return errors.New("card unavailable")
		}
		return t.previewContact(ctx, rows[0].Content.GetContactCard().ContactId)
	case "/share":
		d.share = 0
		if id <= 0 || t.chat.peer == 0 || id == t.chat.peer {
			return errors.New("select a private chat and another contact")
		}
		p, c, err := t.runtime.ContactProfile(ctx, d.owner, id)
		if err != nil {
			return err
		}
		recipient, relation, err := t.runtime.ContactProfile(ctx, d.owner, t.chat.peer)
		if err != nil {
			return err
		}
		if c.GetState() != contactpb.State_STATE_ACCEPTED || relation.GetState() != contactpb.State_STATE_ACCEPTED {
			return errors.New("both users must be contacts")
		}
		d.share, d.recipient = id, t.chat.peer
		t.out(fmt.Sprintf("将 %s 的名片发送给 %s？ /confirm", visible(p.Name), visible(recipient.Name)))
	case "/confirm":
		if d.share == 0 || d.recipient != t.chat.peer {
			return errors.New("use /share CONTACT_ID first")
		}
		card := &messagepb.ContactCardContent{ContactId: d.share}
		d.share = 0
		entry, err := t.runtime.SendMessage(ctx, &messagepb.SendRequest{PeerId: t.chat.peer, Kind: messagepb.Kind_KIND_CONTACT_CARD, Content: &messagepb.MessageContent{Body: &messagepb.MessageContent_ContactCard{ContactCard: card}}})
		if err != nil {
			return err
		}
		t.sent[t.next] = sentMessage{chat: t.chat, id: entry.MsgId}
		t.next = (t.next + 1) % len(t.sent)
		t.printEntry(t.chat, entry)
	}
	return nil
}

func (t *terminal) showGreetings(state *clientpb.RuntimeState) {
	d := &t.discovery
	if d.owner != state.OwnerId {
		*d = discovery{owner: state.OwnerId}
	}
	shown := make(map[int64]int64)
	for _, g := range state.Greetings {
		shown[g.PeerId] = g.ApplicationVersion
		if d.shown[g.PeerId] != g.ApplicationVersion {
			name := visible(g.Name)
			if g.AvatarUrl != "" {
				name += " (" + visible(g.AvatarUrl) + ")"
			}
			t.out(fmt.Sprintf("%s 已通过你的好友申请，打个招呼吧 · /peer %d", name, g.PeerId))
		}
	}
	d.shown = shown
}
