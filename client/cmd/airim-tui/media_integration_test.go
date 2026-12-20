//go:build integration

package main

import (
	"bytes"
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"image"
	"image/png"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/client/core"
	contact "github.com/nyan233/airim/service/contact/client/pb"
)

// Runs the same commands as the interactive and stdin terminals. Supply two
// unused invitations. AIRIM_TEST_VIDEO optionally adds a real MP4 with cover.
func TestTerminalFiles(t *testing.T) {
	url := os.Getenv("AIRIM_TEST_GATEWAY_URL")
	codes := strings.Split(os.Getenv("AIRIM_TEST_INVITATION_CODES"), ",")
	if url == "" || len(codes) < 2 {
		t.Skip("gateway and two fresh invitations required")
	}
	ctx := t.Context()
	must := func(e error) {
		t.Helper()
		if e != nil {
			t.Fatal(e)
		}
	}
	g, e := core.NewGateway(url)
	must(e)
	var output []string
	device := func(i int) *terminal {
		r, e := core.NewRuntime(g, nil)
		must(e)
		t.Cleanup(func() {
			c, cancel := context.WithTimeout(context.Background(), 3*time.Second)
			defer cancel()
			_ = r.Logout(c)
			r.Close()
		})
		name := "tui_file_" + strings.ToLower(rand.Text()[:12])
		must(r.Register(ctx, name, rand.Text(), name, codes[i]))
		return &terminal{runtime: r, out: func(s string) { output = append(output, s) }}
	}
	a, b := device(0), device(1)
	ia, ib := a.runtime.Snapshot().OwnerId, b.runtime.Snapshot().OwnerId
	rel, e := a.runtime.ApplyContact(ctx, ia, ib)
	must(e)
	_, e = b.runtime.Invoke(ctx, &contact.RespondRequest{PeerId: ia, Accept: true, ApplicationVersion: rel.ApplicationVersion}, "contact/Respond")
	must(e)
	cmd := func(c *terminal, line string) []string {
		t.Helper()
		output = nil
		if err := c.handle(ctx, line); err != nil {
			t.Fatalf("%s: %v", strings.Fields(line)[0], err)
		}
		for _, s := range output {
			if strings.Contains(s, "Bearer ") || strings.Contains(s, "/uploads/") {
				t.Fatal("credentials exposed")
			}
		}
		return output
	}
	cmd(a, fmt.Sprintf("/peer %d", ib))
	cmd(b, fmt.Sprintf("/peer %d", ia))
	dir := t.TempDir()
	file := filepath.Join(dir, "sample with spaces.bin")
	data := make([]byte, 7<<20+19)
	_, e = rand.Read(data)
	must(e)
	must(os.WriteFile(file, data, 0600))
	read := func(name string) []byte { t.Helper(); p, err := os.ReadFile(name); must(err); return p }
	save := func(path string, id int64) string { return fmt.Sprintf("/save %d %s", id, path) }
	roundtrip := func(name string) {
		t.Helper()
		cmd(a, "/send "+file)
		id := a.sent[a.next-1].id
		dst := filepath.Join(dir, name+" saved.bin")
		cmd(b, save(dst, id))
		if !bytes.Equal(data, read(dst)) {
			t.Fatal("attachment changed")
		}
		if !errors.Is(b.handle(ctx, save(dst, id)), os.ErrExist) {
			t.Fatal("overwriting existing files must fail")
		}
		cmd(a, fmt.Sprintf("/revoke %d", id))
		if b.handle(ctx, save(dst+".after", id)) == nil {
			t.Fatal("revoked file still accessible")
		}
		t.Log(name, "multi-part download verified, overwrite and post-revoke download refused")
	}
	roundtrip("private")
	var buf bytes.Buffer
	must(png.Encode(&buf, image.NewRGBA(image.Rect(0, 0, 16, 16))))
	picture := filepath.Join(dir, "avatar.png")
	must(os.WriteFile(picture, buf.Bytes(), 0600))
	cmd(a, "/avatar "+picture)
	if a.runtime.Snapshot().GetSession().GetProfile().GetAvatarFileId() == "" {
		t.Fatal("missing avatar file ID")
	}
	upload := func(line string) string {
		t.Helper()
		for _, s := range cmd(a, line) {
			if id, ok := strings.CutPrefix(s, "Uploaded "); ok && strings.HasPrefix(id, "a_") {
				return id
			}
		}
		t.Fatal("missing ID")
		return ""
	}
	publish := func(line string) string {
		t.Helper()
		for _, s := range cmd(a, line) {
			if id, _, ok := strings.Cut(s, " · user "); ok {
				return id
			}
		}
		t.Fatal("missing post")
		return ""
	}
	imageID := upload("/tl upload " + picture)
	id := publish("/tl images " + imageID + " sample")
	path := filepath.Join(dir, "post.png")
	cmd(b, "/tl save "+id+" "+imageID+" "+path)
	if !bytes.Equal(buf.Bytes(), read(path)) {
		t.Fatal("picture changed")
	}
	if video := os.Getenv("AIRIM_TEST_VIDEO"); video != "" {
		cover := upload("/tl cover " + picture)
		clip := upload("/tl upload-video " + cover + " " + video)
		if a.handle(ctx, "/tl video "+clip+" 16000 "+imageID) == nil {
			t.Fatal("unrelated cover accepted")
		}
		id = publish("/tl video " + clip + " 16000 " + cover)
		cmd(b, "/tl save "+id+" "+cover+" "+path+".cover")
		cmd(b, "/tl save "+id+" "+clip+" "+path+".mp4")
		if !bytes.Equal(buf.Bytes(), read(path+".cover")) || !bytes.Equal(read(video), read(path+".mp4")) {
			t.Fatal("timeline video or cover changed")
		}
		t.Log("timeline cover binding, authorized video and cover verified")
	}
	cmd(a, "/newgroup files")
	cmd(a, fmt.Sprintf("/invite %d", ib))
	cmd(b, "/group "+a.chat.group)
	roundtrip("group")
}
