package desktop

import (
	"bytes"
	"crypto/sha256"
	"database/sql"
	"errors"
	"fmt"
	"image/jpeg"
	"os"
	"path/filepath"
	"regexp"
	"sync"
	"time"

	"github.com/nyan233/airim/client/pb"
)

const avatarTTL = 15 * 24 * time.Hour

var digestPattern = regexp.MustCompile("^[a-f0-9]{64}$")
var avatarPattern = regexp.MustCompile(`^av-[a-f0-9]{32}\.img$`)

type media struct {
	mu       sync.Mutex
	root     string
	db       *sql.DB
	leases   map[string]*pb.MediaFile
	versions map[string]int64
	parts    map[string]*partial
}

func (m *media) close() {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.reset()
}
func (m *media) reset() {
	if m.db != nil {
		m.db.Close()
		m.db = nil
	}
	for _, part := range m.parts {
		part.abort()
	}
	m.parts = nil
	m.leases = nil
	m.root = ""
}
func (m *media) open(support, scope string) error {
	root := filepath.Join(support, "media-cache", scope)
	if m.db != nil && root == m.root {
		return nil
	}
	m.reset()
	for _, p := range []string{filepath.Dir(root), root} {
		if err := os.Mkdir(p, 0700); err != nil && !os.IsExist(err) {
			return err
		}
		if st, err := os.Lstat(p); err != nil || !st.IsDir() {
			return errScope
		}
	}
	path := filepath.Join(root, "avatars-v1.sqlite")
	for _, suffix := range []string{"", "-wal", "-shm", "-journal"} {
		if st, err := os.Lstat(path + suffix); !os.IsNotExist(err) && (err != nil || !st.Mode().IsRegular()) {
			return errScope
		}
	}
	db, err := database(path, 256)
	if err != nil {
		return err
	}
	_, err = db.Exec(`PRAGMA auto_vacuum=INCREMENTAL;
CREATE TABLE IF NOT EXISTS avatar_binding(user_id INTEGER PRIMARY KEY,preview_key TEXT NOT NULL,avatar_file_id TEXT NOT NULL,profile_updated_at INTEGER NOT NULL,confirmed_at INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS avatar_image(preview_key TEXT PRIMARY KEY,encoded_bytes BLOB NOT NULL,byte_length INTEGER NOT NULL,content_sha256 TEXT NOT NULL,last_used_at INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS avatar_expiry ON avatar_image(last_used_at);
CREATE TABLE IF NOT EXISTS avatar_file(preview_key TEXT PRIMARY KEY,name TEXT UNIQUE NOT NULL,byte_length INTEGER NOT NULL,content_sha256 TEXT NOT NULL,last_used_at INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS file_expiry ON avatar_file(last_used_at);`)
	if err != nil {
		db.Close()
		return err
	}
	m.root = root
	m.db = db
	m.leases = map[string]*pb.MediaFile{}
	m.versions = map[string]int64{}
	m.parts = map[string]*partial{}
	// Remove only files owned by this cache and missing an index entry.
	// Never follow links or sweep originals, exports or unfamiliar files.
	go m.sweep(root)
	return nil
}

func (m *media) sweep(root string) {
	dir, err := os.Open(root)
	if err != nil {
		return
	}
	defer dir.Close()
	for {
		batch, err := dir.ReadDir(64)
		if len(batch) == 0 {
			return
		}
		for _, item := range batch {
			name := item.Name()
			if !item.Type().IsRegular() || !avatarPattern.MatchString(name) {
				continue
			}
			m.mu.Lock()
			if m.root != root || m.db == nil {
				m.mu.Unlock()
				return
			}
			var present int
			if m.db.QueryRow("SELECT 1 FROM avatar_file WHERE name=?", name).Scan(&present) == sql.ErrNoRows {
				os.Remove(filepath.Join(root, name))
			}
			m.mu.Unlock()
		}
		if err != nil {
			return
		}
	}
}

func validPreview(b []byte) bool {
	if len(b) == 0 || len(b) > 1<<20 {
		return false
	}
	cfg, err := jpeg.DecodeConfig(bytes.NewReader(b))
	return err == nil && cfg.Width > 0 && cfg.Height > 0 && cfg.Width <= 1024 && cfg.Height <= 1024
}

func (m *media) request(d *device, p *connection, q *pb.DesktopMedia) (out *pb.DesktopMedia, err error) {
	if len(q.Files) > 32 {
		return nil, errScope
	}
	uid, auth, gateway := d.store.identity()
	if uid == 0 || auth.GetSessionToken() == "" || hash(fmt.Sprintf("%s/%d/%s", gateway, uid, auth.DeviceId)) != q.Scope {
		return nil, errScope
	}
	m.mu.Lock()
	defer m.mu.Unlock()
	if p.ctx.Err() != nil || d.ctx.Err() != nil {
		return nil, errScope
	}
	if err = m.open(d.support, q.Scope); err != nil {
		return nil, err
	}
	now := time.Now().UnixMilli()
	for id, l := range m.leases {
		if l.Expires <= now {
			delete(m.leases, id)
		}
	}
	out = &pb.DesktopMedia{}
	defer func() {
		if x := recover(); x != nil {
			if f, ok := x.(storeFailure); ok {
				err = f.error
			} else {
				panic(x)
			}
		}
	}()
	if q.Action == pb.DesktopMedia_RESOLVE {
		for _, f := range q.Files {
			b := &pb.MediaFile{UserId: f.UserId, Kind: "avatar"}
			if found(m.db.QueryRow("SELECT preview_key,avatar_file_id,profile_updated_at,confirmed_at FROM avatar_binding WHERE user_id=?", f.UserId).Scan(&b.Key, &b.FileId, &b.Updated, &b.Confirmed)) {
				out.Files = append(out.Files, b)
			}
		}
		return out, nil
	}
	if q.Action == pb.DesktopMedia_RELEASE {
		for _, f := range q.Files {
			delete(m.leases, f.Lease)
		}
		return out, nil
	}
	if len(q.Files) == 0 {
		return nil, errScope
	}
	for _, f := range q.Files {
		if f.Kind != "avatar" {
			m.file(d, p, q, f, out)
			continue
		}
		if f.Key != "" && !digestPattern.MatchString(f.Key) {
			return nil, errScope
		}
		cutoff := now - avatarTTL.Milliseconds()
		switch q.Action {
		case pb.DesktopMedia_BIND:
			_, err = m.db.Exec(`INSERT INTO avatar_binding VALUES(?,?,?,?,?) ON CONFLICT(user_id) DO UPDATE SET
preview_key=excluded.preview_key,avatar_file_id=excluded.avatar_file_id,profile_updated_at=excluded.profile_updated_at,confirmed_at=excluded.confirmed_at
WHERE excluded.profile_updated_at>=profile_updated_at`, f.UserId, f.Key, f.FileId, f.Updated, f.Confirmed)
		case pb.DesktopMedia_PUT:
			m.avatarPut(f.Key, q.Data, now)
		case pb.DesktopMedia_READ:
			if f.FileId != "" {
				require(len(q.Files) == 1 && hash(f.FileId) == f.Key)
				root, version := m.root, m.versions["avatar"]
				var body []byte
				func() {
					m.mu.Unlock()
					defer m.mu.Lock()
					body, err = d.client.Runtime().DesktopPreview(p.ctx, f.FileId)
				}()
				if err != nil {
					return nil, err
				}
				require(root == m.root && m.versions["avatar"] == version && p.ctx.Err() == nil && d.ctx.Err() == nil)
				if !validPreview(body) {
					// Old full-size or animated originals are render-only.
					out.Data = body
					return out, nil
				}
				m.avatarPut(f.Key, body, now)
			}
			if v := m.avatar(f.Key, cutoff); v != nil {
				out.Files = append(out.Files, v)
			}
		case pb.DesktopMedia_REMOVE:
			m.versions["avatar"]++
			m.avatarRemove(f.Key)
		case pb.DesktopMedia_TOUCH:
			for _, table := range []string{"avatar_image", "avatar_file"} {
				_, err = m.db.Exec("UPDATE "+table+" SET last_used_at=? WHERE preview_key=? AND last_used_at<? AND last_used_at>?", min(f.LastUsed, now), f.Key, f.LastUsed, cutoff)
				must(err)
			}
		case pb.DesktopMedia_USAGE:
			u := &pb.MediaFile{Kind: f.Kind}
			err = m.db.QueryRow(`SELECT count(*),coalesce(sum(byte_length),0) FROM (SELECT byte_length FROM avatar_image WHERE last_used_at>? UNION ALL SELECT byte_length FROM avatar_file WHERE last_used_at>?)`, cutoff, cutoff).Scan(&u.Count, &u.Size)
			out.Files = append(out.Files, u)
			for _, suffix := range []string{"", "-journal", "-shm", "-wal"} {
				if info, e := os.Stat(filepath.Join(m.root, "avatars-v1.sqlite") + suffix); e == nil {
					out.DiskBytes += info.Size()
				}
			}
		case pb.DesktopMedia_CLEAR, pb.DesktopMedia_PRUNE:
			all := q.Action == pb.DesktopMedia_CLEAR
			if all {
				m.versions["avatar"]++
				_, err = m.db.Exec("DELETE FROM avatar_binding")
				must(err)
			}
			m.prune(cutoff, all)
		default:
			return nil, errScope
		}
		if err != nil {
			return nil, err
		}
	}
	return out, nil
}

func (m *media) prune(cutoff int64, all bool) {
	for {
		rows, err := m.db.Query("SELECT preview_key FROM avatar_file WHERE last_used_at<=? OR ? UNION ALL SELECT preview_key FROM avatar_image WHERE last_used_at<=? OR ? LIMIT 64", cutoff, all, cutoff, all)
		must(err)
		var keys []string
		for rows.Next() {
			var k string
			err = rows.Scan(&k)
			if err != nil {
				break
			}
			keys = append(keys, k)
		}
		rows.Close()
		must(err)
		must(rows.Err())
		for _, key := range keys {
			m.avatarRemove(key)
		}
		if len(keys) < 64 {
			break
		}
	}
	m.db.Exec("PRAGMA incremental_vacuum(128)")
}

func (m *media) avatarRemove(key string) {
	var name string
	found(m.db.QueryRow("SELECT name FROM avatar_file WHERE preview_key=?", key).Scan(&name))
	_, err := m.db.Exec("DELETE FROM avatar_image WHERE preview_key=?", key)
	must(err)
	_, err = m.db.Exec("DELETE FROM avatar_file WHERE preview_key=?", key)
	must(err)
	m.unlinkAvatar(name)
}
func (m *media) unlinkAvatar(name string) {
	if !avatarPattern.MatchString(name) {
		return
	}
	for id, f := range m.leases {
		if f.RelativePath == name {
			delete(m.leases, id)
		}
	}
	os.Remove(filepath.Join(m.root, name))
}

func (m *media) avatarPut(key string, data []byte, last int64) {
	require(validPreview(data) && digestPattern.MatchString(key))
	var old string
	found(m.db.QueryRow("SELECT name FROM avatar_file WHERE preview_key=?", key).Scan(&old))
	name := fmt.Sprintf("av-%x.img", randomKey()[:16])
	must(m.publish(name, data))
	tx, err := m.db.Begin()
	must(err)
	defer tx.Rollback()
	_, err = tx.Exec("INSERT OR REPLACE INTO avatar_file VALUES(?,?,?,?,?)", key, name, len(data), fmt.Sprintf("%x", sha256.Sum256(data)), last)
	must(err)
	_, err = tx.Exec("DELETE FROM avatar_image WHERE preview_key=?", key)
	must(err)
	must(tx.Commit())
	m.unlinkAvatar(old)
}
func (m *media) publish(name string, b []byte) error {
	file, err := os.CreateTemp(m.root, ".airim-*.part")
	if err != nil {
		return err
	}
	defer os.Remove(file.Name())
	if err = writeFull(file, b); err == nil {
		err = file.Sync()
	}
	if e := file.Close(); err == nil {
		err = e
	}
	if err != nil {
		return err
	}
	return os.Rename(file.Name(), filepath.Join(m.root, name))
}

func (m *media) avatar(key string, cutoff int64) *pb.MediaFile {
	f := &pb.MediaFile{Key: key, Kind: "avatar"}
	if !found(m.db.QueryRow("SELECT name,byte_length,content_sha256,last_used_at FROM avatar_file WHERE preview_key=? AND last_used_at>?", key, cutoff).Scan(&f.RelativePath, &f.Size, &f.Digest, &f.LastUsed)) {
		// Only materialise the requested legacy BLOB. The original timestamp
		// survives conversion and a failed rename cannot consume the blob.
		var b []byte
		if !found(m.db.QueryRow("SELECT encoded_bytes,byte_length,content_sha256,last_used_at FROM avatar_image WHERE preview_key=? AND last_used_at>? AND length(encoded_bytes) BETWEEN 1 AND 1048576", key, cutoff).Scan(&b, &f.Size, &f.Digest, &f.LastUsed)) {
			return nil
		}
		if !validPreview(b) || int64(len(b)) != f.Size || fmt.Sprintf("%x", sha256.Sum256(b)) != f.Digest {
			m.avatarRemove(key)
			return nil
		}
		m.avatarPut(key, b, f.LastUsed)
		return m.avatar(key, cutoff)
	}
	if !avatarPattern.MatchString(f.RelativePath) || f.Size <= 0 || f.Size > 1<<20 {
		return nil
	}
	info, err := os.Lstat(filepath.Join(m.root, f.RelativePath))
	if err != nil || !info.Mode().IsRegular() || info.Size() != f.Size {
		m.avatarRemove(key)
		return nil
	}
	if len(m.leases) >= 256 {
		must(errors.New("too many outstanding avatar reads"))
	}
	f.Lease = fmt.Sprintf("%x", randomKey()[:16])
	f.Expires = time.Now().Add(30 * time.Second).UnixMilli()
	m.leases[f.Lease] = f
	return f
}
