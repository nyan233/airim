package desktop

import (
	"database/sql"
	"sort"

	"github.com/nyan233/airim/client/pb"
	m "github.com/nyan233/airim/client/pb/message"
)

func (t transaction) read(r *pb.StoreRequest) *pb.StoreReply {
	out := &pb.StoreReply{Revision: t.rev}
	k := r.Chat
	require(k != nil)
	if r.Operation == pb.StoreOperation_STORE_PENDING {
		var data []byte
		if found(t.QueryRow("SELECT data FROM send_queue WHERE owner=? AND peer=? AND room=? AND client_id=?", t.owner, k.PeerId, k.GroupId, r.ClientMsgId).Scan(&data)) {
			out.Pending = decode(data, new(pb.PendingSend))
		}
		return out
	}
	id := t.chat(k)
	if id == 0 {
		return out
	}
	var row *sql.Row
	mid := r.MessageId
	switch r.Operation {
	case pb.StoreOperation_STORE_MESSAGE:
		if mid == 0 {
			row = t.QueryRow("SELECT entry_pb FROM message_row WHERE chat_id=? ORDER BY msg_id DESC LIMIT 1", id)
		} else {
			row = t.QueryRow("SELECT entry_pb FROM message_row WHERE chat_id=? AND msg_id=?", id, mid)
		}
	case pb.StoreOperation_STORE_BASELINE:
		t.each("SELECT msg_id,revoked_at_ms FROM message_row WHERE chat_id=? AND msg_id>=? ORDER BY msg_id LIMIT 100", []any{id, r.AfterId}, func(row *sql.Rows) {
			e := new(m.Entry)
			must(row.Scan(&e.MsgId, &e.RevokedAtMs))
			out.Entries = append(out.Entries, e)
		})
	case pb.StoreOperation_STORE_BLOCKS:
		out.LastBlockId = -1
		found(t.QueryRow("SELECT block_id,ended FROM message_block WHERE chat_id=? AND msg_id=? ORDER BY block_id DESC LIMIT 1", id, mid).Scan(&out.LastBlockId, &out.Ended))
		if r.AfterId >= 0 {
			t.each("SELECT data FROM message_block WHERE chat_id=? AND msg_id=? AND block_id>=? ORDER BY block_id LIMIT 50", []any{id, mid, r.AfterId}, func(row *sql.Rows) {
				var data []byte
				must(row.Scan(&data))
				out.Blocks = append(out.Blocks, decode(data, new(m.Block)))
			})
		}
	case pb.StoreOperation_STORE_ECHO:
		row = t.QueryRow("SELECT entry_pb FROM message_row WHERE chat_id=? AND sender_id=? AND client_msg_id=? AND client_msg_id<>''", id, t.owner, r.ClientMsgId)
	case pb.StoreOperation_STORE_NOTICE:
		row = t.QueryRow("SELECT entry_pb FROM message_row WHERE chat_id=? AND unread=1 AND msg_id>? AND msg_id<=? ORDER BY msg_id DESC LIMIT 1", id, r.AfterId, mid)
	default:
		must(errScope)
	}
	var data []byte
	if row != nil && found(row.Scan(&data)) {
		out.Entries = append(out.Entries, decode(data, new(m.Entry)))
	}
	return out
}

func (s *Store) page(q *pb.DesktopQuery) (*pb.DesktopPage, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if q.Owner <= 0 || q.Owner != s.header.OwnerId || s.header.GetSession().GetSessionToken() == "" {
		return nil, errScope
	}
	p := &pb.DesktopPage{Revision: s.rev}
	err := s.transact(func(t transaction) {
		target := func() *pb.StoreChat { require(len(q.Chats) == 1 && q.Chats[0] != nil); return q.Chats[0] }
		switch q.Kind {
		case pb.DesktopQuery_SUMMARIES:
			p.Reset_ = q.After < 0 || q.After > t.rev || t.rev-q.After > 512
			const cols = `h.progress,coalesce(h.unread,0),coalesce(h.mentions,0),coalesce(h.version,0),
 coalesce(h.latest,0),coalesce(h.activity,0),coalesce(h.joined,0),
 coalesce((SELECT min(msg_id) FROM message_row WHERE chat_id=h.id AND unread=1 AND mention=1),0)`
			query := "SELECT h.peer,h.room," + cols + " FROM chat h WHERE h.owner=? ORDER BY activity DESC,id DESC"
			args := []any{t.owner}
			if !p.Reset_ {
				query = "SELECT c.peer,c.room," + cols + ` FROM
 (SELECT DISTINCT peer,room FROM local_change WHERE rev>?) c
 LEFT JOIN chat h ON h.peer=c.peer AND h.room=c.room AND h.owner=?`
				args = []any{q.After, t.owner}
			}
			t.each(query, args, func(row *sql.Rows) {
				k := new(pb.StoreChat)
				r := &pb.DesktopRow{Chat: k}
				must(row.Scan(&k.PeerId, &k.GroupId, &r.Progress, &r.Unread, &r.Mentions, &r.Version, &r.Latest, &r.Activity, &k.JoinedRevision, &r.FirstMention))
				p.Rows = append(p.Rows, r)
			})
		case pb.DesktopQuery_READ:
			require(q.Read != nil && q.Read.Operation != pb.StoreOperation_STORE_COMMIT)
			p.Result = t.read(q.Read)
		case pb.DesktopQuery_CANDIDATES:
			id := t.chat(target())
			t.each("SELECT msg_id,kind FROM message_row WHERE chat_id=? AND received=1 AND msg_id>? AND msg_id<=? ORDER BY msg_id LIMIT 500", []any{id, q.After, q.Through}, func(row *sql.Rows) { var a, b int64; must(row.Scan(&a, &b)); p.Candidates = append(p.Candidates, a, b) })
		case pb.DesktopQuery_PREVIEWS:
			require(len(q.Chats) <= 100)
			for _, k := range q.Chats {
				var b []byte
				found(t.QueryRow("SELECT preview FROM chat WHERE owner=? AND peer=? AND room=? AND joined=?", t.owner, k.PeerId, k.GroupId, k.JoinedRevision).Scan(&b))
				p.Previews = append(p.Previews, b)
			}
		case pb.DesktopQuery_FAILED:
			t.each(`SELECT peer_id,group_id,client_msg_id,created_at_ms,kind,content,error_source,error_code,error_message,blocked_by_me
 FROM failed_messages WHERE gateway=? AND owner_id=? ORDER BY created_at_ms,rowid`, []any{t.gateway, t.owner}, func(row *sql.Rows) {
				f := new(pb.PendingSend)
				e := new(pb.ServiceError)
				r := &pb.DesktopRow{Failed: f, Error: e}
				var b []byte
				must(row.Scan(&f.PeerId, &f.GroupId, &f.ClientMsgId, &r.Activity, &f.Kind, &b, &e.Source, &e.Code, &e.Message, &r.Blocked))
				f.Content = decode(b, new(m.MessageContent))
				p.Rows = append(p.Rows, r)
			})
		case pb.DesktopQuery_BLOCKED:
			t.exec("UPDATE failed_messages SET blocked_by_me=? WHERE gateway=? AND owner_id=? AND peer_id=? AND blocked_by_me=-1", q.Blocked, t.gateway, t.owner, target().PeerId)
		case pb.DesktopQuery_WINDOW:
			t.window(target(), q, p)
		default:
			must(errScope)
		}
	})
	return p, err
}

func (t transaction) window(k *pb.StoreChat, q *pb.DesktopQuery, p *pb.DesktopPage) {
	w := &pb.ConversationState{PeerId: k.PeerId, GroupId: k.GroupId}
	p.Window = w
	id := t.chat(k)
	if id == 0 {
		return
	}
	var head, lo, hi int64
	var progress []byte
	must(t.QueryRow("SELECT latest,progress FROM chat WHERE id=?", id).Scan(&head, &progress))
	floor := max(1, decode(progress, new(pb.ConversationState)).FirstVisibleMsgId)
	cur := q.After
	if cur == 0 {
		cur = head
	}
	if cur < floor {
		return
	}
	if !found(t.QueryRow("SELECT lo,hi FROM coverage WHERE chat_id=? AND delivery=0 AND lo<=? AND hi>=? ORDER BY lo DESC LIMIT 1", id, cur, cur).Scan(&lo, &hi)) {
		p.Earlier = true
		p.Later = true
		return
	}
	lo = max(lo, floor)
	n, budget := int(q.Count), int(q.Budget)
	require(n > 0 && n <= 250 && budget > 0 && budget <= 2560*1024)
	take := func(start, end int64, limit int, desc bool) bool {
		if start > end {
			return false
		}
		order := "ASC"
		if desc {
			order = "DESC"
		}
		rows, err := t.Query("SELECT entry_pb FROM message_row WHERE chat_id=? AND msg_id BETWEEN ? AND ? ORDER BY msg_id "+order+" LIMIT ?", id, start, end, limit+1)
		must(err)
		defer rows.Close()
		for rows.Next() {
			if limit <= 0 {
				return true
			}
			var b []byte
			must(rows.Scan(&b))
			if len(w.Messages) > 0 && len(b) > budget {
				return true
			}
			budget -= len(b)
			limit--
			w.Messages = append(w.Messages, decode(b, new(m.Entry)))
		}
		must(rows.Err())
		return false
	}
	p.Earlier = lo > floor
	p.Later = hi < head
	switch {
	case q.Direction == 0 && q.After > 0:
		p.Earlier = take(lo, cur, n/2+1, true) || p.Earlier
		if cur < hi {
			p.Later = take(cur+1, hi, n-len(w.Messages), false) || p.Later
		}
	case q.Direction > 0:
		if cur < hi {
			p.Later = take(cur+1, hi, n, false) || p.Later
		}
		p.Earlier = cur > floor
	default:
		end := cur - 1
		if q.After == 0 {
			end = hi
		} else if q.Direction == -2 {
			end = cur
		}
		p.Earlier = take(lo, end, n, true) || p.Earlier
		p.Later = cur < head
	}
	sort.Slice(w.Messages, func(i, j int) bool { return w.Messages[i].MsgId < w.Messages[j].MsgId })
	for _, e := range w.Messages {
		if e.Kind != m.Kind_KIND_MULTI_BLOCK || e.RevokedAtMs != 0 {
			continue
		}
		t.each("SELECT data FROM message_block WHERE chat_id=? AND msg_id=? ORDER BY block_id LIMIT 50", []any{id, e.MsgId}, func(row *sql.Rows) {
			var data []byte
			must(row.Scan(&data))
			if budget < len(data) && len(w.Blocks) > 0 {
				budget = 0
				return
			}
			budget -= len(data)
			w.Blocks = append(w.Blocks, decode(data, new(m.Block)))
		})
	}
}
