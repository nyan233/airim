package desktop

import (
	"database/sql"
	"fmt"
	"github.com/nyan233/airim/client/pb"
	msg "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
)

// The pre-paging desktop build stores opened bodies separately from the
// envelope-free device snapshot. Keep its schema and per-device vault names.
const privateSchema = `
CREATE TABLE IF NOT EXISTS private_messages(
  scope TEXT NOT NULL,peer INTEGER NOT NULL,id INTEGER NOT NULL,
  sender INTEGER NOT NULL,revoked INTEGER NOT NULL DEFAULT 0,
  envelope BLOB,plaintext TEXT,media_key BLOB,
  PRIMARY KEY(scope,peer,id),
  CHECK ((revoked>0 AND envelope IS NULL AND plaintext IS NULL) OR
    (revoked=0 AND (envelope IS NULL) != (plaintext IS NULL))),
  CHECK (media_key IS NULL OR plaintext IS NOT NULL));
CREATE TABLE IF NOT EXISTS private_records(
  scope TEXT NOT NULL,name TEXT NOT NULL,value BLOB NOT NULL,
  PRIMARY KEY(scope,name));
CREATE TABLE IF NOT EXISTS private_seals(
  scope TEXT NOT NULL,peer INTEGER NOT NULL,client_id TEXT NOT NULL,
  input_hash TEXT NOT NULL,request BLOB NOT NULL,
  PRIMARY KEY(scope,peer,client_id));`

func vaultScope(h *pb.RuntimeState) string {
	if h.OwnerId <= 0 || h.Session.GetProfile().GetId() != h.OwnerId || h.Session.GetDeviceId() == "" || h.Session.GetSessionToken() == "" {
		return ""
	}
	return "airim-private-v1-" + hash(fmt.Sprintf("%s/%d/%s", h.GatewayEndpoint, h.OwnerId, h.Session.DeviceId))
}

// Commit or revoke the envelope before advancing the delivery cursor.
// A replay must not overwrite verified text or revive a revoked record.
func (t transaction) stagePrivate(peer int64, e *msg.Entry) {
	if t.vault == "" || peer <= 0 || e.MsgId <= 0 {
		return
	}
	enc := e.Content.GetEncrypted()
	if e.RevokedAtMs > 0 {
		t.revokePrivate(peer, e.MsgId, e.RevokedAtMs)
	} else if e.Kind == msg.Kind_KIND_ENCRYPTED && len(enc.GetEnvelopes()) != 0 {
		t.exec("INSERT OR IGNORE INTO private_messages(scope,peer,id,sender,envelope) VALUES(?,?,?,?,?)", t.vault, peer, e.MsgId, e.SenderId, encode(enc))
		enc.Envelopes = nil
	}
	if e.SenderId == t.owner && e.ClientMsgId != "" && e.Kind == msg.Kind_KIND_ENCRYPTED {
		t.exec("DELETE FROM private_seals WHERE scope=? AND peer=? AND client_id=?", t.vault, peer, e.ClientMsgId)
	}
}
func (t transaction) revokePrivate(peer, id, at int64) {
	if t.vault != "" && peer > 0 {
		t.exec("UPDATE private_messages SET revoked=?,plaintext=NULL,envelope=NULL,media_key=NULL WHERE scope=? AND peer=? AND id=? AND revoked=0", at, t.vault, peer, id)
	}
}

func (s *Store) private(q *pb.DesktopPrivate) (*pb.DesktopPrivate, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if q.Scope == "" || q.Scope != vaultScope(s.header) || len(q.Rows) > 100 {
		return nil, errScope
	}
	out := new(pb.DesktopPrivate)
	err := s.transact(func(t transaction) {
		scope, peer := t.vault, q.Peer
		switch q.Operation {
		case pb.DesktopPrivate_READ_BODIES:
			require(peer > 0)
			for _, item := range q.Rows {
				require(item.Id > 0)
				r := &pb.DesktopPrivateRow{Id: item.Id}
				var text sql.NullString
				if found(t.QueryRow(`SELECT sender,revoked,envelope,plaintext,media_key FROM private_messages
                    WHERE scope=? AND peer=? AND id=?`, scope, peer, item.Id).Scan(&r.Sender, &r.Revoked, &r.Envelope, &text, &r.ProtectedMediaKey)) {
					if text.Valid {
						r.Plaintext = &text.String
					}
					out.Rows = append(out.Rows, r)
				} else {
					// A v2 file from before the vault integration may still
					// carry the original envelope. Read it from the device DB.
					var b []byte
					if !found(t.QueryRow(`SELECT m.entry_pb FROM message_row m JOIN chat c ON c.id=m.chat_id
                        WHERE c.owner=? AND c.peer=? AND c.room='' AND m.msg_id=?`, t.owner, peer, item.Id).Scan(&b)) {
						continue
					}
					e := decode(b, new(msg.Entry))
					if e.RevokedAtMs > 0 || e.Kind != msg.Kind_KIND_ENCRYPTED || len(e.Content.GetEncrypted().GetEnvelopes()) == 0 {
						continue
					}
					r.Sender = e.SenderId
					r.Envelope = encode(e.Content.GetEncrypted())
					t.stagePrivate(peer, e)
					t.exec(`UPDATE message_row SET entry_pb=? WHERE chat_id IN (SELECT id FROM chat WHERE owner=? AND peer=? AND room='') AND msg_id=?`, encode(e), t.owner, peer, r.Id)
					out.Rows = append(out.Rows, r)
				}
			}
		case pb.DesktopPrivate_OPEN_BODY:
			require(peer > 0 && len(q.Rows) == 1)
			row := q.Rows[0]
			require(row.Id > 0 && row.Plaintext != nil && len(row.Envelope) > 0)
			n, err := t.exec(`UPDATE private_messages SET envelope=NULL,plaintext=?,media_key=?
               WHERE scope=? AND peer=? AND id=? AND sender=? AND revoked=0 AND envelope=?`, *row.Plaintext, row.ProtectedMediaKey, scope, peer, row.Id, row.Sender, row.Envelope).RowsAffected()
			must(err)
			out.Updated = n == 1
		case pb.DesktopPrivate_READ_RECORD:
			found(t.QueryRow("SELECT value FROM private_records WHERE scope=? AND name=?", scope, q.Name).Scan(&out.Value))
		case pb.DesktopPrivate_WRITE_RECORD:
			require(q.Name != "")
			if q.Value == nil {
				t.exec("DELETE FROM private_records WHERE scope=? AND name=?", scope, q.Name)
			} else {
				t.exec("INSERT OR REPLACE INTO private_records VALUES(?,?,?)", scope, q.Name, q.Value)
			}
		case pb.DesktopPrivate_FIND_SEAL:
			require(peer > 0 && q.Name != "")
			if q.Value != nil {
				v := new(msg.SendRequest)
				require(q.InputHash != "" && proto.Unmarshal(q.Value, v) == nil && v.ClientMsgId == q.Name && v.PeerId == peer && v.GroupId == "" && v.Kind == msg.Kind_KIND_ENCRYPTED && v.SessionToken == "")
				t.exec("INSERT OR IGNORE INTO private_seals VALUES(?,?,?,?,?)", scope, peer, q.Name, q.InputHash, q.Value)
			}
			found(t.QueryRow("SELECT input_hash,request FROM private_seals WHERE scope=? AND peer=? AND client_id=?", scope, peer, q.Name).Scan(&out.InputHash, &out.Value))
		case pb.DesktopPrivate_FORGET_SEAL:
			require(peer > 0 && q.Name != "")
			t.exec("DELETE FROM private_seals WHERE scope=? AND peer=? AND client_id=?", scope, peer, q.Name)
		default:
			must(errScope)
		}
	})
	return out, err
}
