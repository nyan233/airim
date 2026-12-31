// Package desktop hosts the native client's runtime separately from Flutter.
package desktop

import (
	"crypto/rand"
	"crypto/sha256"
	"database/sql"
	"encoding/binary"
	"errors"
	"fmt"
	"net/url"
	"os"
	"path/filepath"
	"runtime"
	"sync"
	"sync/atomic"

	_ "github.com/mattn/go-sqlite3"
	"github.com/nyan233/airim/client/core"
	"github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

// The existing offline importer creates the schema, validates the legacy
// fingerprint and checkpoints conversion. Never start a runtime on partial data.
var ErrMigration = errors.New("device requires offline migration")
var errScope = errors.New("inactive or stale desktop session")

func nonce() int64 {
	var b [8]byte
	rand.Read(b[:])
	return int64(binary.BigEndian.Uint64(b[:])>>2) + 1
}

func exclusive(path string) (*os.File, error) {
	f, err := os.OpenFile(path, os.O_RDWR|os.O_CREATE, 0600)
	if err != nil {
		return nil, err
	}
	if err = lockFile(f); err != nil {
		f.Close()
		return nil, err
	}
	return f, nil
}

func database(path string, cache int) (*sql.DB, error) {
	p, err := filepath.Abs(path)
	if err != nil {
		return nil, err
	}
	p = filepath.ToSlash(p)
	if runtime.GOOS == "windows" {
		p = "/" + p
	}
	u := url.URL{Scheme: "file", Path: p}
	db, err := sql.Open("sqlite3", u.String()+fmt.Sprintf("?_busy_timeout=4000&_cache_size=-%d&_synchronous=FULL&_txlock=immediate", cache))
	if err != nil {
		return nil, err
	}
	db.SetMaxOpenConns(1)
	return db, nil
}

type Store struct {
	mu         sync.Mutex
	writer     *os.File
	db         *sql.DB
	header     *pb.RuntimeState
	published  atomic.Pointer[pb.RuntimeState]
	epoch, rev int64
}

func OpenStore(path, gateway string) (store *Store, err error) {
	file := path + ".sqlite"
	lock, err := exclusive(file + ".writer")
	if err != nil {
		return nil, fmt.Errorf("device writer busy: %w", err)
	}
	s := &Store{writer: lock, epoch: nonce(), header: new(pb.RuntimeState)}
	defer func() {
		if store == nil {
			s.Close()
		}
	}()
	if _, err = os.Stat(file); os.IsNotExist(err) {
		return nil, ErrMigration
	} else if err != nil {
		return nil, err
	}
	s.db, err = database(file, 1024)
	if err != nil {
		return nil, err
	}
	var version int
	if err = s.db.QueryRow("PRAGMA user_version").Scan(&version); err != nil {
		return nil, err
	}
	if version == 0 {
		return nil, ErrMigration
	}
	if version != 2 {
		return nil, errors.New("unsupported device schema")
	}
	var header []byte
	if err = s.db.QueryRow("SELECT header,rev FROM local_device WHERE id=1").Scan(&header, &s.rev); err != nil {
		return nil, err
	}
	if err = proto.Unmarshal(header, s.header); err != nil {
		return nil, err
	}
	if !validHeader(s.header, gateway, "") {
		return nil, errors.New("incompatible device header")
	}
	if _, err = s.db.Exec("PRAGMA journal_mode=WAL"); err != nil {
		return nil, err
	}
	if _, err = s.db.Exec(privateSchema); err != nil {
		return nil, err
	}
	s.published.Store(s.header)
	return s, nil
}

func validHeader(h *pb.RuntimeState, gateway, device string) bool {
	return h.GatewayEndpoint == gateway && (device == "" || device == h.DeviceInstanceId) && (h.Session == nil || h.Session.GetProfile().GetId() == h.OwnerId) && len(h.Conversations)+len(h.PendingSends) == 0
}

func (s *Store) Close() {
	if s.db != nil {
		s.db.Close()
	}
	s.writer.Close()
}

// Keep SQL and decoding failures inside the transaction. A failed step
// unwinds to transact, which never publishes a revision before commit.
type storeFailure struct{ error }

func must(err error) {
	if err != nil {
		panic(storeFailure{err})
	}
}
func require(ok bool) {
	if !ok {
		must(errScope)
	}
}
func encode(m proto.Message) []byte {
	b, err := proto.MarshalOptions{Deterministic: true}.Marshal(m)
	must(err)
	return b
}
func decode[T proto.Message](b []byte, m T) T { must(proto.Unmarshal(b, m)); return m }

type transaction struct {
	*sql.Tx
	owner, rev     int64
	gateway, vault string
}

func (t transaction) exec(query string, args ...any) sql.Result {
	r, err := t.Exec(query, args...)
	must(err)
	return r
}
func (t transaction) each(q string, args []any, fn func(*sql.Rows)) {
	rows, err := t.Query(q, args...)
	must(err)
	defer rows.Close()
	for rows.Next() {
		fn(rows)
	}
	must(rows.Err())
}
func found(err error) bool {
	if errors.Is(err, sql.ErrNoRows) {
		return false
	}
	must(err)
	return true
}
func (s *Store) transact(fn func(transaction)) (err error) {
	tx, err := s.db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	defer func() {
		if x := recover(); x != nil {
			if failure, ok := x.(storeFailure); ok {
				err = failure.error
			} else {
				panic(x)
			}
		}
	}()
	fn(transaction{tx, s.header.OwnerId, s.rev, s.header.GatewayEndpoint, vaultScope(s.header)})
	return tx.Commit()
}

func (t transaction) bootstrap() *pb.RuntimeState {
	h := &pb.RuntimeState{OwnerId: t.owner}
	t.each("SELECT progress FROM chat WHERE owner=?", []any{t.owner}, func(r *sql.Rows) {
		var b []byte
		must(r.Scan(&b))
		c := decode(b, new(pb.ConversationState))
		require(len(c.Messages)+len(c.Blocks) == 0)
		h.Conversations = append(h.Conversations, c)
	})
	t.each("SELECT peer,room,client_id FROM send_queue WHERE owner=? ORDER BY ordinal", []any{t.owner}, func(r *sql.Rows) {
		p := new(pb.PendingSend)
		must(r.Scan(&p.PeerId, &p.GroupId, &p.ClientMsgId))
		h.PendingSends = append(h.PendingSends, p)
	})
	return h
}

func (s *Store) options() (*core.RuntimeOptions, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	h := proto.CloneOf(s.header)
	err := s.transact(func(t transaction) {
		b := t.bootstrap()
		h.Conversations = b.Conversations
		h.PendingSends = b.PendingSends
	})
	if err != nil {
		return nil, err
	}
	return &core.RuntimeOptions{Initial: h, Paged: &core.PagedStore{Epoch: s.epoch, Revision: s.rev, Exchange: s.exchange}}, nil
}

func (s *Store) exchange(q *pb.StoreRequest) (out *pb.StoreReply, err error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if q.Epoch != s.epoch {
		return &pb.StoreReply{Conflict: true}, nil
	}
	header := s.header
	err = s.transact(func(t transaction) {
		if q.Operation != pb.StoreOperation_STORE_COMMIT {
			if q.OwnerId != t.owner || header.Session == nil {
				out = &pb.StoreReply{Rejected: true}
				return
			}
			out = t.read(q)
			return
		}
		hash := fmt.Sprintf("%x", sha256.Sum256(encode(q)))
		var rev int64
		var epoch, tx sql.NullInt64
		var digest sql.NullString
		var reply []byte
		must(t.QueryRow("SELECT rev,epoch,tx,digest,reply FROM local_device WHERE id=1").Scan(&rev, &epoch, &tx, &digest, &reply))
		out = &pb.StoreReply{Conflict: true}
		if epoch.Int64 == s.epoch && tx.Int64 == q.TxId {
			if digest.String == hash {
				out = decode(reply, new(pb.StoreReply))
			}
			return
		}
		if q.BaseRevision != t.rev || rev != t.rev || q.OwnerId != t.owner || q.TxId <= 0 {
			return
		}
		t.rev++
		out = &pb.StoreReply{Revision: t.rev}
		if h := q.Metadata; h != nil {
			require(validHeader(h, t.gateway, header.DeviceInstanceId))
			header = proto.CloneOf(h)
			if t.owner != h.OwnerId {
				require(h.GetSession().GetSessionToken() != "" && len(q.Changes)+len(q.Removed)+len(q.Completed)+len(q.Queued)+len(q.Revocations) == 0 && q.Failure == nil)
				t.owner = h.OwnerId
				out.Restored = t.bootstrap()
				for _, c := range out.Restored.Conversations {
					if c.ConfirmedCursor != 0 {
						c.ConfirmedCursor = 0
						t.exec("UPDATE chat SET progress=? WHERE owner=? AND peer=? AND room=?", encode(c), t.owner, c.PeerId, c.GroupId)
					}
				}
			}
			t.exec("UPDATE local_device SET header=? WHERE id=1", encode(h))
		}
		t.vault = vaultScope(header)
		t.apply(q, out)
		t.exec("DELETE FROM local_change WHERE rev<=?", t.rev-512)
		t.exec("UPDATE local_device SET rev=?,epoch=?,tx=?,digest=?,reply=? WHERE id=1", t.rev, s.epoch, q.TxId, hash, encode(out))
	})
	if err != nil {
		return nil, err
	}
	if !out.Conflict && q.Operation == pb.StoreOperation_STORE_COMMIT {
		s.rev = out.Revision
		s.header = header
		s.published.Store(header)
	}
	return out, nil
}
