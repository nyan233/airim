package desktop

import (
	"database/sql"
	"math"
	"strings"
	"time"

	"github.com/nyan233/airim/client/pb"
	m "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

func (t transaction) chat(c *pb.StoreChat) int64 {
	require(c != nil)
	var id, joined int64
	if found(t.QueryRow("SELECT id,joined FROM chat WHERE owner=? AND peer=? AND room=?", t.owner, c.PeerId, c.GroupId).Scan(&id, &joined)) {
		require(joined == c.JoinedRevision)
	}
	return id
}

func (t transaction) drop(id, peer int64, room string) {
	for _, table := range []string{"message_row", "message_block", "coverage", "revoked_message"} {
		t.exec("DELETE FROM "+table+" WHERE chat_id=?", id)
	}
	t.exec("DELETE FROM send_queue WHERE owner=? AND peer=? AND room=?", t.owner, peer, room)
	t.exec("DELETE FROM failed_messages WHERE gateway=? AND owner_id=? AND peer_id=? AND group_id=?", t.gateway, t.owner, peer, room)
	t.exec("DELETE FROM chat WHERE id=?", id)
}

func (t transaction) ensure(c *pb.ConversationState) (int64, *pb.ConversationState) {
	var id int64
	var progress []byte
	if found(t.QueryRow("SELECT id,progress FROM chat WHERE owner=? AND peer=? AND room=?", t.owner, c.PeerId, c.GroupId).Scan(&id, &progress)) {
		prev := decode(progress, new(pb.ConversationState))
		require(prev.JoinedRevision <= c.JoinedRevision)
		if prev.JoinedRevision == c.JoinedRevision {
			return id, prev
		}
		if prev.JoinedRevision == 0 && c.FirstVisibleMsgId <= 1 {
			t.exec("UPDATE chat SET joined=? WHERE id=?", c.JoinedRevision, id)
			return id, prev
		}
		t.drop(id, c.PeerId, c.GroupId)
	}
	id, err := t.exec("INSERT INTO chat(owner,peer,room,joined,floor,progress,version) VALUES(?,?,?,?,?,?,?)", t.owner, c.PeerId, c.GroupId, c.JoinedRevision, max(1, c.FirstVisibleMsgId), encode(c), t.rev).LastInsertId()
	must(err)
	return id, proto.CloneOf(c)
}

func nextID(n int64) int64 {
	if n == math.MaxInt64 {
		return n
	}
	return n + 1
}

// Browsing coverage (0) never advances the device acknowledgement (1).
func (t transaction) cover(id, delivery, lo, hi int64) {
	if lo <= 0 || hi < lo {
		return
	}
	var first, last sql.NullInt64
	must(t.QueryRow("SELECT min(lo),max(hi) FROM coverage WHERE chat_id=? AND delivery=? AND lo<=? AND hi>=?", id, delivery, nextID(hi), lo-1).Scan(&first, &last))
	if first.Valid {
		lo = min(first.Int64, lo)
		hi = max(last.Int64, hi)
		t.exec("DELETE FROM coverage WHERE chat_id=? AND delivery=? AND lo BETWEEN ? AND ?", id, delivery, lo, hi)
	}
	t.exec("INSERT INTO coverage VALUES(?,?,?,?)", id, delivery, lo, hi)
}

func (t transaction) revoke(id int64, c *pb.ConversationState, mid, at int64, replace bool) {
	if at <= 0 || mid < max(1, c.FirstVisibleMsgId) {
		return
	}
	t.revokePrivate(c.PeerId, mid, at)
	t.exec("INSERT OR IGNORE INTO revoked_message VALUES(?,?,?)", id, mid, at)
	t.exec("DELETE FROM message_block WHERE chat_id=? AND msg_id=?", id, mid)
	for i, v := range c.PendingStreamIds {
		if v == mid {
			c.PendingStreamIds = append(c.PendingStreamIds[:i], c.PendingStreamIds[i+1:]...)
			break
		}
	}
	var b []byte
	if replace && found(t.QueryRow("SELECT entry_pb FROM message_row WHERE chat_id=? AND msg_id=? AND revoked_at_ms=0", id, mid).Scan(&b)) {
		e := decode(b, new(m.Entry))
		e.Content = nil
		e.RevokedAtMs = at
		t.exec("UPDATE message_row SET entry_pb=?,revoked_at_ms=?,unread=0,mention=0 WHERE chat_id=? AND msg_id=?", encode(e), at, id, mid)
	}
}

func (t transaction) put(id int64, c *pb.ConversationState, e *m.Entry, received bool) {
	mid := e.MsgId
	if mid < max(1, c.FirstVisibleMsgId) {
		return
	}
	var old bool
	var revoked, at int64
	var clientID string
	if found(t.QueryRow("SELECT received,revoked_at_ms,client_msg_id FROM message_row WHERE chat_id=? AND msg_id=?", id, mid).Scan(&old, &revoked, &clientID)) {
		received = received || old
		if e.ClientMsgId == "" {
			e.ClientMsgId = clientID
		}
	}
	if found(t.QueryRow("SELECT revoked_at_ms FROM revoked_message WHERE chat_id=? AND msg_id=?", id, mid).Scan(&at)) {
		revoked = at
	}
	if revoked > 0 {
		e.RevokedAtMs = revoked
	}
	if e.RevokedAtMs > 0 {
		e.Content = nil
		t.revoke(id, c, mid, e.RevokedAtMs, false)
	}
	t.stagePrivate(c.PeerId, e)
	mine := e.SenderId == t.owner
	unread := received && !mine && e.RevokedAtMs == 0 && mid > c.OwnRead.GetReadThrough()
	for _, span := range c.OwnRead.GetExtra() {
		if span.First <= mid && mid <= span.Last {
			unread = false
		}
	}
	mention := false
	rich := e.Content.GetRichText()
	if c.JoinedRevision > 0 && mid > c.JoinedAfterMsgId && rich.GetMentionRevision() >= c.JoinedRevision {
		for _, n := range rich.Nodes {
			if n.MentionUserId == t.owner {
				mention = true
				break
			}
		}
	}
	t.exec(`INSERT INTO message_row VALUES(?,?,?,?,?,?,?,?,?,?,?)
ON CONFLICT(chat_id,msg_id) DO UPDATE SET sender_id=excluded.sender_id,client_msg_id=excluded.client_msg_id,
sent_at_ms=excluded.sent_at_ms,kind=excluded.kind,revoked_at_ms=excluded.revoked_at_ms,
received=excluded.received,unread=excluded.unread,mention=excluded.mention,entry_pb=excluded.entry_pb`, id, mid, e.SenderId, e.ClientMsgId, e.SentAtMs, e.Kind, e.RevokedAtMs, received, unread, mention, encode(e))
	if mine && e.ClientMsgId != "" {
		t.exec("DELETE FROM send_queue WHERE owner=? AND peer=? AND room=? AND client_id=?", t.owner, c.PeerId, c.GroupId, e.ClientMsgId)
		t.exec("DELETE FROM failed_messages WHERE gateway=? AND owner_id=? AND peer_id=? AND group_id=? AND client_msg_id=?", t.gateway, t.owner, c.PeerId, c.GroupId, e.ClientMsgId)
	}
}

func short(s string) string {
	n := 0
	for i := range s {
		if n == 128 {
			return s[:i]
		}
		n++
	}
	return s
}
func preview(e *m.Entry) *m.Entry {
	v := &m.Entry{MsgId: e.MsgId, SenderId: e.SenderId, ClientMsgId: e.ClientMsgId, Kind: e.Kind, SentAtMs: e.SentAtMs, RevokedAtMs: e.RevokedAtMs}
	if e.RevokedAtMs != 0 || e.Kind == m.Kind_KIND_ENCRYPTED || e.Content == nil {
		return v
	}
	switch b := e.Content.Body.(type) {
	case *m.MessageContent_Text:
		v.Content = &m.MessageContent{Body: &m.MessageContent_Text{Text: &m.TextContent{Text: short(b.Text.Text)}}}
	case *m.MessageContent_RichText:
		var s strings.Builder
		for _, n := range b.RichText.Nodes {
			s.WriteString(n.Text)
			if s.Len() >= 512 {
				break
			}
		}
		v.Content = &m.MessageContent{Body: &m.MessageContent_Text{Text: &m.TextContent{Text: short(s.String())}}}
	case *m.MessageContent_Link:
		v.Content = &m.MessageContent{Body: &m.MessageContent_Link{Link: &m.LinkContent{Title: short(b.Link.Title), Url: short(b.Link.Url)}}}
	case *m.MessageContent_Call, *m.MessageContent_ContactCard:
		v.Content = e.Content
	}
	return v
}

func (t transaction) failure(f *pb.RuntimeEvent) {
	p, e := f.Send, f.Error
	require(p != nil && e != nil)
	forbidden := e.Source == "message" && e.Code == int32(m.ErrorCode_MESSAGE_FORBIDDEN)
	var body []byte
	var kind int32
	if found(t.QueryRow("SELECT content,kind FROM failed_messages WHERE gateway=? AND owner_id=? AND peer_id=? AND group_id=? AND client_msg_id=?", t.gateway, t.owner, p.PeerId, p.GroupId, p.ClientMsgId).Scan(&body, &kind)) {
		require(int32(p.Kind) == kind && proto.Equal(decode(body, new(m.MessageContent)), p.Content))
	} else if !forbidden {
		return
	}
	blocked := 0
	if forbidden && p.PeerId > 0 {
		blocked = -1
	}
	t.exec(`INSERT INTO failed_messages VALUES(?,?,?,?,?,?,?,?,?,?,?,?)
 ON CONFLICT(gateway,owner_id,peer_id,group_id,client_msg_id)
 DO UPDATE SET error_source=excluded.error_source,error_code=excluded.error_code,
 error_message=excluded.error_message,blocked_by_me=excluded.blocked_by_me`,
		t.gateway, t.owner, p.PeerId, p.GroupId, p.ClientMsgId, time.Now().UnixMilli(), p.Kind, encode(p.Content), e.Source, e.Code, e.Message, blocked)
}

func (t transaction) apply(q *pb.StoreRequest, out *pb.StoreReply) {
	for _, ref := range q.Removed {
		if id := t.chat(ref); id != 0 {
			t.drop(id, ref.PeerId, ref.GroupId)
		}
		t.exec("INSERT OR IGNORE INTO local_change VALUES(?,?,?)", t.rev, ref.PeerId, ref.GroupId)
	}
	for _, p := range q.Queued {
		t.exec("INSERT OR IGNORE INTO send_queue(owner,peer,room,client_id,data) VALUES(?,?,?,?,?)", t.owner, p.PeerId, p.GroupId, p.ClientMsgId, encode(p))
	}
	for _, p := range q.Completed {
		t.exec("DELETE FROM send_queue WHERE owner=? AND peer=? AND room=? AND client_id=?", t.owner, p.PeerId, p.GroupId, p.ClientMsgId)
	}
	if q.Failure != nil {
		t.failure(q.Failure)
	}
	for _, delta := range q.Changes {
		c := proto.CloneOf(delta)
		entries, blocks := c.Messages, c.Blocks
		c.Messages = nil
		c.Blocks = nil
		id, prev := t.ensure(c)
		if q.History {
			c = prev
		} else {
			require(c.Cursor >= prev.Cursor)
		}
		lo, hi := int64(math.MaxInt64), int64(0)
		for _, e := range entries {
			t.put(id, c, e, !q.History)
			mid := e.MsgId
			if mid < c.FirstVisibleMsgId {
				continue
			}
			lo = min(mid, lo)
			hi = max(mid, hi)
			t.cover(id, 0, mid, mid)
			if !q.History && mid > c.Cursor {
				t.cover(id, 1, mid, mid)
			}
		}
		if q.History {
			if !q.HasMore {
				lo = max(1, c.FirstVisibleMsgId)
			}
			if q.BeforeId > 0 {
				hi = q.BeforeId - 1
			}
			t.cover(id, 0, lo, hi)
		} else {
			if c.Cursor > prev.Cursor {
				t.cover(id, 0, max(c.FirstVisibleMsgId, prev.Cursor+1), c.Cursor)
			}
			var end sql.NullInt64
			must(t.QueryRow("SELECT max(hi) FROM coverage WHERE chat_id=? AND delivery=1 AND lo<=?", id, nextID(c.Cursor)).Scan(&end))
			if end.Valid {
				c.Cursor = max(c.Cursor, end.Int64)
				t.exec("DELETE FROM coverage WHERE chat_id=? AND delivery=1 AND hi<=?", id, c.Cursor)
			}
			require(c.ConfirmedCursor <= c.Cursor)
		}
		for _, r := range q.Revocations {
			if k := r.Chat; k != nil && k.PeerId == c.PeerId && k.GroupId == c.GroupId && k.JoinedRevision == c.JoinedRevision {
				t.revoke(id, c, r.MessageId, r.RevokedAtMs, true)
			}
		}
		for _, b := range blocks {
			if b.MsgId >= c.FirstVisibleMsgId {
				t.exec("INSERT OR IGNORE INTO message_block SELECT ?,?,?,?,? WHERE NOT EXISTS(SELECT 1 FROM revoked_message WHERE chat_id=? AND msg_id=?)", id, b.MsgId, b.BlockId, b.Type == "end", encode(b), id, b.MsgId)
			}
		}
		if !proto.Equal(c.OwnRead, prev.OwnRead) {
			t.exec("UPDATE message_row SET unread=0 WHERE chat_id=? AND unread=1 AND msg_id<=?", id, c.OwnRead.GetReadThrough())
			for _, span := range c.OwnRead.GetExtra() {
				t.exec("UPDATE message_row SET unread=0 WHERE chat_id=? AND unread=1 AND msg_id BETWEEN ? AND ?", id, span.First, span.Last)
			}
		}
		t.exec("UPDATE chat SET progress=?,version=? WHERE id=?", encode(c), t.rev, id)
		if len(entries)+len(q.Revocations) > 0 {
			var data []byte
			if found(t.QueryRow("SELECT entry_pb FROM message_row WHERE chat_id=? ORDER BY msg_id DESC LIMIT 1", id).Scan(&data)) {
				last := preview(decode(data, new(m.Entry)))
				t.exec("UPDATE chat SET latest=?,activity=?,preview=? WHERE id=?", last.MsgId, last.SentAtMs, encode(last), id)
			}
		}
		t.exec("INSERT OR IGNORE INTO local_change VALUES(?,?,?)", t.rev, c.PeerId, c.GroupId)
		out.Progress = append(out.Progress, c)
	}
}
