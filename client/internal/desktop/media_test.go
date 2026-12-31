package desktop

import (
	"bytes"
	"context"
	"fmt"
	"image"
	"image/jpeg"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/nyan233/airim/client/pb"
)

func TestLegacyAvatarFileAndScope(t *testing.T) {
	d := &device{ctx: context.Background(), store: testStore(t), support: t.TempDir()}
	m := &d.media
	defer m.close()
	p := &connection{ctx: d.ctx}
	scope := hash(testGateway + "/7/test")
	if err := m.open(d.support, scope); err != nil {
		t.Fatal(err)
	}
	now := time.Now().Add(-14 * 24 * time.Hour).UnixMilli()
	var buf bytes.Buffer
	if err := jpeg.Encode(&buf, image.NewRGBA(image.Rect(0, 0, 16, 16)), nil); err != nil {
		t.Fatal(err)
	}
	b := buf.Bytes()
	key := hash("first")
	for i, k := range []string{key, hash("corrupt"), hash("expired")} {
		last := now
		if i == 2 {
			last -= 2 * 24 * 3600000
		}
		digest := hash(string(b))
		if i == 1 {
			digest = "broken"
		}
		if _, err := m.db.Exec("INSERT INTO avatar_image VALUES(?,?,?,?,?)", k, b, len(b), digest, last); err != nil {
			t.Fatal(err)
		}
	}
	r := func(action pb.DesktopMedia_Action, files ...*pb.MediaFile) *pb.DesktopMedia {
		t.Helper()
		result, err := m.request(d, p, &pb.DesktopMedia{Scope: scope, Action: action, Files: files})
		if err != nil {
			t.Fatal(err)
		}
		return result
	}
	f := &pb.MediaFile{Kind: "avatar", UserId: 42, Key: key, Updated: 17}
	r(pb.DesktopMedia_BIND, f)
	r(pb.DesktopMedia_BIND, &pb.MediaFile{Kind: "avatar", UserId: 42, Key: hash("stale"), Updated: 1})
	if b := r(pb.DesktopMedia_RESOLVE, f); len(b.Files) != 1 || b.Files[0].Key != key {
		t.Fatal(b)
	}
	page := r(pb.DesktopMedia_READ, f, &pb.MediaFile{Kind: "avatar", Key: hash("corrupt")}, &pb.MediaFile{Kind: "avatar", Key: hash("expired")})
	if len(page.Files) != 1 || len(page.Data) != 0 || page.Files[0].LastUsed != now {
		t.Fatal(page)
	}
	v := page.Files[0]
	path := filepath.Join(m.root, v.RelativePath)
	if got, err := os.ReadFile(path); err != nil || !bytes.Equal(got, b) {
		t.Fatal("avatar migration", err)
	}
	if r(pb.DesktopMedia_READ, f).Files[0].RelativePath != v.RelativePath {
		t.Fatal("cache miss after conversion")
	}
	r(pb.DesktopMedia_RELEASE, v)
	var n int
	if err := m.db.QueryRow("SELECT COUNT(*) FROM avatar_image WHERE preview_key=?", key).Scan(&n); err != nil || n != 0 {
		t.Fatal("legacy BLOB survived", err)
	}
	r(pb.DesktopMedia_PRUNE, f)
	if _, err := m.request(d, p, &pb.DesktopMedia{Scope: hash("other"), Action: pb.DesktopMedia_READ, Files: []*pb.MediaFile{f}}); err == nil {
		t.Fatal("cross-account reference")
	}
	original := filepath.Join(m.root, fmt.Sprintf("a_%032x.jpg", 1))
	if err := os.WriteFile(original, b, 0600); err != nil {
		t.Fatal(err)
	}
	probe := r(pb.DesktopMedia_PROBE, &pb.MediaFile{Kind: "image", Key: fmt.Sprintf("a_%032x.image.jpg", 1)})
	if probe.Files[0].RelativePath != filepath.Base(original) {
		t.Fatal("lost pre-category attachment")
	}
	r(pb.DesktopMedia_CLEAR, f)
	if _, err := os.Stat(original); err != nil {
		t.Fatal("avatar sweep removed original")
	}
	if _, err := os.Stat(path); !os.IsNotExist(err) {
		t.Fatal("avatar not cleared")
	}
}
func TestClearDuringPublish(t *testing.T) {
	d := &device{ctx: context.Background(), store: testStore(t), support: t.TempDir()}
	defer d.media.close()
	p := &connection{ctx: d.ctx}
	f := &pb.MediaFile{Kind: "image", Key: fmt.Sprintf("a_%032x.image.jpg", 1), Digest: hash("test"), Size: 4}
	q := &pb.DesktopMedia{Action: pb.DesktopMedia_APPEND, Scope: hash(testGateway + "/7/test"), Data: []byte("test"), Files: []*pb.MediaFile{f}}
	if _, err := d.media.request(d, p, q); err != nil {
		t.Fatal(err)
	}
	q.Action = pb.DesktopMedia_CLEAR
	if _, err := d.media.request(d, p, q); err != nil {
		t.Fatal(err)
	}
	q.Action = pb.DesktopMedia_PUBLISH
	if _, err := d.media.request(d, p, q); err == nil {
		t.Fatal("late publication")
	}
	q.Action = pb.DesktopMedia_PROBE
	f.Key = "../escape.jpg"
	if _, err := d.media.request(d, p, q); err == nil {
		t.Fatal("path traversal")
	}
}
