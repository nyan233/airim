package desktop

import (
	"database/sql"
	"encoding/base64"
	"fmt"
	"os"
	"path"
	"path/filepath"
	"strings"
	"sync"
	"time"
	"unicode"

	group "github.com/nyan233/airim/client/pb/group"
	msg "github.com/nyan233/airim/client/pb/message"
	user "github.com/nyan233/airim/client/pb/user"
	jjs "github.com/nyan233/jjs-go"
	"github.com/rivo/uniseg"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
)

// Only these presentation fields reach the platform. The activation value
// remains a separate, opaque reference with no display text in it.
type presentation struct {
	title, body, photo string
	english            bool
}

type directory struct {
	mu     sync.RWMutex
	owner  int64
	device string
	people map[int64]string
	groups map[string]string
}

// Retain just display names from the authenticated requests already made by
// the chat UI. A toast or incoming call never waits for a profile RPC.
func (b *directory) observe(owner int64, device string, reply *anypb.Any) {
	if owner <= 0 || device == "" || reply == nil {
		return
	}
	var value proto.Message
	switch {
	case reply.MessageIs(&user.ProfileResponse{}):
		value = new(user.ProfileResponse)
	case reply.MessageIs(&group.GroupResponse{}):
		value = new(group.GroupResponse)
	case reply.MessageIs(&group.GroupsResponse{}):
		value = new(group.GroupsResponse)
	case reply.MessageIs(&group.MembersResponse{}):
		value = new(group.MembersResponse)
	default:
		return
	}
	if reply.UnmarshalTo(value) != nil {
		return
	}
	b.mu.Lock()
	defer b.mu.Unlock()
	if b.owner != owner || b.device != device {
		b.owner, b.device = owner, device
		b.people = make(map[int64]string)
		b.groups = make(map[string]string)
	}
	person := func(id int64, name string) {
		if id > 0 && name != "" && (len(b.people) < 4096 || b.people[id] != "") {
			b.people[id] = noticeLine(name, 80)
		}
	}
	room := func(g *group.Group) {
		if g.GetGroupId() != "" && (len(b.groups) < 2048 || b.groups[g.GroupId] != "") {
			b.groups[g.GroupId] = noticeLine(g.Name, 80)
		}
	}
	switch v := value.(type) {
	case *user.ProfileResponse:
		person(v.Profile.GetId(), v.Profile.GetName())
	case *group.GroupResponse:
		room(v.Group)
	case *group.GroupsResponse:
		for _, g := range v.Groups {
			room(g)
		}
	case *group.MembersResponse:
		for _, m := range v.Members {
			person(m.UserId, m.Name)
		}
	}
}

func (d *device) displayName(id int64, room string) string {
	state := d.store.published.Load()
	if room == "" {
		for _, c := range state.Contacts {
			if c.PeerId == id && strings.TrimSpace(c.Remark) != "" {
				return noticeLine(c.Remark, 80)
			}
		}
	}
	b := &d.names
	b.mu.RLock()
	defer b.mu.RUnlock()
	if b.owner == state.OwnerId && b.device == state.Session.GetDeviceId() {
		if room != "" {
			return b.groups[room]
		}
		if name := b.people[id]; name != "" {
			return name
		}
	}
	if room == "" {
		for _, g := range state.Greetings {
			if g.PeerId == id {
				return noticeLine(g.Name, 80)
			}
		}
	}
	return ""
}

// Probe already published avatars without downloading, decoding, migrating
// BLOBs or renewing the 15-day lifetime. Never stall ringing on another writer.
func (d *device) portrait(id int64) string {
	m := &d.media
	if id <= 0 || !m.mu.TryLock() {
		return ""
	}
	defer m.mu.Unlock()
	owner, auth, gateway := d.store.identity()
	if m.db == nil || auth.GetSessionToken() == "" || filepath.Base(m.root) != hash(fmt.Sprintf("%s/%d/%s", gateway, owner, auth.DeviceId)) {
		return ""
	}
	var file string
	var size int64
	err := m.db.QueryRow(`SELECT f.name,f.byte_length FROM avatar_binding b JOIN avatar_file f ON b.preview_key=f.preview_key
      WHERE b.user_id=? AND f.last_used_at>?`, id, time.Now().Add(-avatarTTL).UnixMilli()).Scan(&file, &size)
	if err != nil || !avatarPattern.MatchString(file) || size <= 0 || size > 1<<20 {
		return ""
	}
	p := filepath.Join(m.root, file)
	info, err := os.Lstat(p)
	if err != nil || !info.Mode().IsRegular() || info.Size() != size {
		return ""
	}
	return p
}

func noticeLine(text string, limit int) string {
	line := strings.Join(strings.FieldsFunc(text, func(r rune) bool {
		return unicode.IsSpace(r) || unicode.IsControl(r) || r >= 0x202a && r <= 0x202e || r >= 0x2066 && r <= 0x2069
	}), " ")
	g := uniseg.NewGraphemes(line)
	end := 0
	for i := 1; g.Next(); i++ {
		if i == limit {
			end, _ = g.Positions()
		}
		if i > limit {
			return line[:end] + "…"
		}
	}
	return line
}

type locale bool

func (l locale) pick(zh, en string) string {
	if l {
		return en
	}
	return zh
}
func (d *device) language() locale { return locale(d.text("zh", "en") == "en") }

func (l locale) preview(kind msg.Kind, c *msg.MessageContent) string {
	switch kind {
	case msg.Kind_KIND_IMAGE, msg.Kind_KIND_VIDEO, msg.Kind_KIND_AUDIO:
		label := l.pick("图片", "Image")
		if kind == msg.Kind_KIND_AUDIO {
			label = l.pick("语音", "Voice")
		}
		if kind == msg.Kind_KIND_VIDEO {
			label = l.pick("视频", "Video")
		}
		return strings.TrimSpace("[" + label + "] " + c.GetMedia().GetCaption())
	case msg.Kind_KIND_FILE:
		label := l.pick("[文件]", "[File]")
		name := strings.ReplaceAll(c.GetMedia().GetFilename(), "\\", "/")
		if name == "" || strings.Contains(name, "://") || strings.HasSuffix(name, "/") {
			return label
		}
		name = strings.TrimSpace(path.Base(name))
		if name == "." || name == ".." || name == "" || resourceID.MatchString(name) {
			return label
		}
		return label + " " + name
	case msg.Kind_KIND_CALL:
		return l.pick("[通话]", "[Call]")
	case msg.Kind_KIND_CONTACT_CARD:
		return l.pick("[名片]", "[Contact card]")
	case msg.Kind_KIND_ENCRYPTED:
		return l.pick("[加密消息]", "[Encrypted message]")
	}
	var text string
	switch {
	case c.GetLink() != nil:
		text = c.GetLink().Title
	case c.GetRichText() != nil:
		var b strings.Builder
		for _, n := range c.GetRichText().Nodes {
			b.WriteString(n.Text)
			if b.Len() > 4096 {
				break
			}
		}
		text = b.String()
	default:
		text = c.GetText().GetText()
	}
	if strings.TrimSpace(text) != "" {
		return text
	}
	if kind == msg.Kind_KIND_LINK {
		return l.pick("[链接]", "[Link]")
	}
	return l.pick("[消息]", "[Message]")
}

// Only use a previously verified local body. Never fetch device secrets or
// display an encrypted-media descriptor, file key, or an opaque envelope.
func (l locale) opened(protocol string, plain string) string {
	if protocol == "airim-sealed-text-v1" && strings.TrimSpace(plain) != "" {
		return plain
	}
	if protocol == "airim-sealed-media-v1" {
		var body struct {
			Version int    `json:"version"`
			Type    string `json:"type"`
			Name    string `json:"name"`
			Kind    int32  `json:"kind"`
			Link    string `json:"link"`
		}
		if jjs.Unmarshal([]byte(plain), &body) == nil && body.Version == 1 {
			switch body.Type {
			case "link":
				link := new(msg.LinkContent)
				bytes, err := base64.StdEncoding.DecodeString(body.Link)
				if err == nil && proto.Unmarshal(bytes, link) == nil && link.Title != "" {
					return link.Title
				}
				return l.pick("[链接]", "[Link]")
			case "media":
				k := msg.Kind(body.Kind)
				switch k {
				case msg.Kind_KIND_IMAGE, msg.Kind_KIND_AUDIO, msg.Kind_KIND_VIDEO, msg.Kind_KIND_FILE:
					return l.preview(k, &msg.MessageContent{Body: &msg.MessageContent_Media{Media: &msg.MediaContent{Filename: body.Name}}})
				}
			}
		}
	}
	return l.preview(msg.Kind_KIND_ENCRYPTED, nil)
}

// Fetch the exact eligible committed entry, not chat.preview (which can
// point to our own later message). Recheck membership, account and revocation.
func (a *alerts) content(n notification) (presentation, bool, bool) {
	d := a.d
	h := d.store.published.Load()
	k := n.chat
	if h.OwnerId != n.owner || h.Session.GetDeviceId() != n.device || h.Session.GetSessionToken() == "" {
		return presentation{}, false, false
	}
	var entry []byte
	var count, id int64
	var plain sql.NullString
	err := d.store.db.QueryRow(`SELECT m.entry_pb,c.unread,c.id,p.plaintext
      FROM chat c JOIN message_row m ON m.chat_id=c.id
      LEFT JOIN private_messages p ON p.scope=? AND c.room='' AND p.peer=c.peer
        AND p.id=m.msg_id AND p.sender=m.sender_id AND p.revoked=0
      WHERE c.owner=? AND c.peer=? AND c.room=? AND c.joined=? AND m.msg_id=?
          AND m.unread=1 AND m.sender_id<>c.owner AND m.revoked_at_ms=0`,
		vaultScope(h), n.owner, k.PeerId, k.GroupId, k.JoinedRevision, n.mid).Scan(&entry, &count, &id, &plain)
	e := new(msg.Entry)
	if err != nil || proto.Unmarshal(entry, e) != nil || e.RevokedAtMs != 0 {
		return presentation{}, false, false
	}
	l := d.language()
	text := l.preview(e.Kind, e.Content)
	pending := false
	if e.Kind == msg.Kind_KIND_ENCRYPTED {
		pending = !plain.Valid
		if plain.Valid {
			text = l.opened(e.Content.GetEncrypted().GetProtocol(), plain.String)
		}
	} else if e.Kind == msg.Kind_KIND_MULTI_BLOCK {
		rows, err := d.store.db.Query("SELECT data FROM message_block WHERE chat_id=? AND msg_id=? ORDER BY block_id LIMIT 50", id, n.mid)
		if err == nil {
			var b strings.Builder
			for rows.Next() && b.Len() < 4096 {
				var raw []byte
				block := new(msg.Block)
				if rows.Scan(&raw) == nil && proto.Unmarshal(raw, block) == nil && (block.Content.GetText() != nil || block.Content.GetRichText() != nil) {
					b.WriteString(l.preview(block.Kind, block.Content))
				}
			}
			rows.Close()
			if b.Len() > 0 {
				text = b.String()
			}
		}
	}
	name := d.displayName(k.PeerId, k.GroupId)
	if name == "" {
		name = "AirIM"
	}
	if count > 1 {
		suffix := fmt.Sprintf(l.pick("（%d 条未读）", " (%d unread)"), count)
		name = noticeLine(name, 80-uniseg.GraphemeClusterCount(suffix)) + suffix
	}
	photo := ""
	if k.GroupId != "" {
		if sender := d.displayName(e.SenderId, ""); sender != "" {
			text = sender + l.pick("：", ": ") + text
		}
	} else {
		photo = d.portrait(k.PeerId)
	}
	return presentation{title: name, body: noticeLine(text, 180), photo: photo, english: bool(l)}, true, pending
}
