package desktop

import (
	"crypto/sha256"
	"fmt"
	hashpkg "hash"
	"os"
	"path/filepath"
	"regexp"
	"strings"

	"github.com/nyan233/airim/client/pb"
	asset "github.com/nyan233/airim/client/pb/media"
	m "github.com/nyan233/airim/client/pb/message"
)

var original = regexp.MustCompile(`^(a_[a-f0-9]{32})\.(?:(image|audio|video|file)\.)?([a-z0-9]{1,8})$`)
var thumbnail = regexp.MustCompile(`^thumb-[a-f0-9]{64}\.jpg$`)
var infoFile = regexp.MustCompile(`^info-a_[a-f0-9]{32}\.(image|audio|video|file|thumbnail)\.pb$`)
var resourceID = regexp.MustCompile(`^a_[a-f0-9]{32}$`)

func category(name string) string {
	if thumbnail.MatchString(name) {
		return "thumbnail"
	}
	if v := infoFile.FindStringSubmatch(name); v != nil {
		return v[1]
	}
	v := original.FindStringSubmatch(name)
	if v == nil {
		return ""
	}
	if v[2] != "" {
		return v[2]
	}
	switch v[3] {
	case "jpg", "jpeg", "png", "gif", "webp", "bmp", "avif", "heic", "heif":
		return "image"
	case "mp4", "mov", "mkv", "webm", "m4v", "avi":
		return "video"
	case "mp3", "m4a", "aac", "wav", "ogg", "opus", "flac", "amr":
		return "audio"
	}
	return "file"
}

type partial struct {
	file       *os.File
	hash       hashpkg.Hash
	offset     int64
	name, kind string
	peer       uint64
}

func (p *partial) abort() { p.file.Close(); os.Remove(p.file.Name()) }
func (m *media) release(peer uint64) {
	m.mu.Lock()
	defer m.mu.Unlock()
	for id, p := range m.parts {
		if p.peer == peer {
			p.abort()
			delete(m.parts, id)
		}
	}
	clear(m.leases)
}

func (m *media) file(d *device, conn *connection, q *pb.DesktopMedia, f *pb.MediaFile, out *pb.DesktopMedia) {
	name := f.Key
	require(f.Kind != "" && len(q.Files) <= 8)
	if q.Action == pb.DesktopMedia_USAGE || q.Action == pb.DesktopMedia_CLEAR || q.Action == pb.DesktopMedia_PROBE && resourceID.MatchString(name) {
		entries, err := os.ReadDir(m.root)
		must(err)
		u := &pb.MediaFile{Kind: f.Kind}
		if q.Action == pb.DesktopMedia_CLEAR {
			m.versions[f.Kind]++
			for id, p := range m.parts {
				if p.kind == f.Kind {
					p.abort()
					delete(m.parts, id)
				}
			}
		}
		for _, entry := range entries {
			n := entry.Name()
			kind := category(n)
			if kind == "" || !entry.Type().IsRegular() {
				continue
			}
			if q.Action == pb.DesktopMedia_PROBE {
				if strings.HasPrefix(n, name+".") {
					out.Files = append(out.Files, &pb.MediaFile{RelativePath: n, Kind: kind})
					return
				}
				continue
			}
			if kind != f.Kind {
				continue
			}
			if q.Action == pb.DesktopMedia_CLEAR {
				if os.Remove(filepath.Join(m.root, n)) != nil {
					u.Count++
				}
			} else if !infoFile.MatchString(n) {
				if st, err := entry.Info(); err == nil {
					u.Count++
					u.Size += st.Size()
				}
			}
		}
		if q.Action != pb.DesktopMedia_PROBE {
			out.Files = append(out.Files, u)
		}
		return
	}
	require(category(name) == f.Kind)
	path := filepath.Join(m.root, name)
	switch q.Action {
	case pb.DesktopMedia_PROBE:
		v := &pb.MediaFile{RelativePath: name, Kind: f.Kind, Version: m.versions[f.Kind]}
		if match := original.FindStringSubmatch(name); match != nil {
			legacy := match[1] + "." + match[3]
			if st, e := os.Lstat(filepath.Join(m.root, legacy)); e == nil && st.Mode().IsRegular() {
				v.RelativePath = legacy
			}
		}
		if st, e := os.Lstat(filepath.Join(m.root, v.RelativePath)); e == nil {
			require(st.Mode().IsRegular())
			v.Size = st.Size()
		} else {
			require(os.IsNotExist(e))
		}
		out.Files = append(out.Files, v)
	case pb.DesktopMedia_PUT:
		require(infoFile.MatchString(name) && len(q.Data) <= 16384 || thumbnail.MatchString(name) && len(q.Data) <= 1<<20)
		must(m.publish(name, q.Data))
	case pb.DesktopMedia_APPEND:
		require(original.MatchString(name) && digestPattern.MatchString(f.Digest) && f.Size > 0)
		part := m.parts[f.Lease]
		if f.Lease == "" {
			require(len(m.parts) < 8 && q.Offset == 0)
			file, err := os.CreateTemp(m.root, ".airim-*.part")
			must(err)
			part = &partial{file: file, hash: sha256.New(), peer: conn.peer, name: name, kind: f.Kind}
			f.Lease = fmt.Sprintf("%x", randomKey()[:16])
			m.parts[f.Lease] = part
		}
		require(part != nil && part.peer == conn.peer && part.name == name && part.offset == q.Offset)
		data := q.Data
		if q.Chat != nil {
			req := decode(data, new(asset.DownloadChunkRequest))
			require(req.Resource != nil && req.Resource.MsgId == q.MessageId && req.Resource.PeerId == q.Chat.PeerId && req.Resource.GroupId == q.Chat.GroupId && strings.HasPrefix(name, req.Resource.ResourceId+"."))
			// Do not hold the file queue while waiting for S3. Clearing a category
			// invalidates the part even if the object server replies afterwards.
			func() {
				m.mu.Unlock()
				defer m.mu.Lock()
				owner, auth, _ := d.store.identity()
				must(d.checkMedia(owner, q, req.Resource.ResourceId))
				must(credential(req.ProtoReflect(), localToken(auth.GetSessionToken()), auth.GetSessionToken()))
				result, err := d.client.Runtime().Invoke(conn.ctx, req, "media/DownloadChunk")
				must(err)
				data = result.(*asset.ChunkResponse).Data
			}()
			require(m.parts[f.Lease] == part && part.offset == q.Offset)
		}
		require(len(data) > 0 && part.offset+int64(len(data)) <= f.Size)
		must(writeFull(part.file, data))
		part.hash.Write(data)
		part.offset += int64(len(data))
		out.Offset = part.offset
		out.Files = append(out.Files, f)
	case pb.DesktopMedia_ABORT, pb.DesktopMedia_PUBLISH:
		part := m.parts[f.Lease]
		require(part != nil && part.name == name && part.peer == conn.peer)
		delete(m.parts, f.Lease)
		defer part.abort()
		if q.Action == pb.DesktopMedia_ABORT {
			return
		}
		require(f.Size == part.offset && fmt.Sprintf("%x", part.hash.Sum(nil)) == f.Digest)
		if q.Chat != nil {
			owner, _, _ := d.store.identity()
			must(d.checkMedia(owner, q, strings.Split(name, ".")[0]))
		}
		must(part.file.Sync())
		must(part.file.Close())
		must(os.Rename(part.file.Name(), path))
		f.RelativePath = name
		out.Files = append(out.Files, f)
	default:
		must(errScope)
	}
}
func (d *device) checkMedia(owner int64, q *pb.DesktopMedia, id string) error {
	if q.MessageId <= 0 {
		return errScope
	}
	page, err := d.store.page(&pb.DesktopQuery{Owner: owner, Kind: pb.DesktopQuery_READ, Read: &pb.StoreRequest{Operation: pb.StoreOperation_STORE_MESSAGE, Chat: q.Chat, MessageId: q.MessageId}})
	if err != nil || len(page.Result.Entries) != 1 {
		return errScope
	}
	e := page.Result.Entries[0]
	if e.RevokedAtMs != 0 {
		return errScope
	}
	if e.Kind == m.Kind_KIND_MULTI_BLOCK {
		for after := int64(0); ; {
			blocks, err := d.store.page(&pb.DesktopQuery{Owner: owner, Kind: pb.DesktopQuery_READ, Read: &pb.StoreRequest{Operation: pb.StoreOperation_STORE_BLOCKS, Chat: q.Chat, MessageId: q.MessageId, AfterId: after}})
			if err != nil || len(blocks.Result.Blocks) == 0 {
				return errScope
			}
			for _, b := range blocks.Result.Blocks {
				if b.GetContent().GetMedia().GetResourceId() == id {
					return nil
				}
				after = b.BlockId + 1
			}
		}
	}
	if e.GetContent().GetMedia().GetResourceId() != id {
		return errScope
	}
	return nil
}
