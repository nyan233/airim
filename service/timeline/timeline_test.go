package timeline

import (
	"testing"
	"time"

	"github.com/nyan233/airim/service/timeline/client/model"
	"github.com/nyan233/airim/service/timeline/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

func TestVisibilityBoundaries(t *testing.T) {
	for _, tc := range []struct {
		window     pb.VisibilityWindow
		start, end string
	}{
		{1, "2026-01-01", "2026-01-04"}, {2, "2026-01-01", "2026-01-08"},
		{3, "2028-01-31", "2028-02-29"}, {4, "2026-08-31", "2027-02-28"}, {4, "2026-01-31", "2026-07-31"},
	} {
		parse := func(s string) int64 {
			d, err := time.Parse(time.RFC3339Nano, s+"T17:31:05.123Z")
			if err != nil {
				t.Fatal(err)
			}
			return d.UnixMilli()
		}
		p := &model.Post{AuthorId: 1, PublishedAtMs: parse(tc.start)}
		q := (&Server{now: time.Now}).query(t.Context(), nil, 2)
		q.accounts[1] = &model.Account{VisibilityWindow: int64(tc.window)}
		q.permissions[pair{1, 2}] = &model.Permission{AllowView: true}
		q.relationships[pair{2, 1}] = access{friendship: 1}
		until := parse(tc.end)
		q.at = until - 1
		if ok, end, err := q.visible(p); err != nil || !ok || end != until {
			t.Fatalf("%v: %v %d %v", tc, ok, end, err)
		}
		q.at++
		if ok, _, _ := q.visible(p); ok {
			t.Fatal("visible on exclusive deadline")
		}
		q.viewer = 1
		if ok, end, _ := q.visible(p); !ok || end != 0 {
			t.Fatal("author expired")
		}
		q.viewer = 2
		q.accounts[1].VisibilityWindow = 5
		if ok, _, _ := q.visible(p); !ok {
			t.Fatal("expanding window did not restore post")
		}
		q.permissions[pair{1, 2}].AllowView = false
		if ok, _, _ := q.visible(p); ok {
			t.Fatal("permission bypass")
		}
		q.viewer = 1
		p.RevokedAtMs = until
		if ok, _, _ := q.visible(p); ok {
			t.Fatal("revoked post visible to author")
		}
	}
}

func TestPostVariants(t *testing.T) {
	for _, raw := range []string{
		`{"image_text":{"text":"hello"}}`, `{"image_text":{"image_ids":["a","b"]}}`,
		`{"link":{"url":"https://example.com/"}}`, `{"video":{"video_id":"v","cover_id":"c","duration_ms":500}}`,
	} {
		var content pb.PostContent
		if err := jjs.Unmarshal([]byte(raw), &content); err != nil {
			t.Fatal(err)
		}
		if _, err := references(&content); err != nil {
			t.Fatal(err)
		}
		data, err := jjs.Marshal(&content)
		var again pb.PostContent
		if err != nil || jjs.Unmarshal(data, &again) != nil || !proto.Equal(&content, &again) {
			t.Fatal(raw)
		}
	}
	for _, raw := range []string{`{}`, `{"image_text":{},"link":{"url":"https://example.com"}}`, `{"image_text":{"text":" "}}`, `{"link":{"url":"javascript:bad"}}`, `{"video":{"video_id":"v"}}`, `{"image_text":{"image_ids":["id","id"]}}`} {
		var content pb.PostContent
		if jjs.Unmarshal([]byte(raw), &content) == nil {
			if _, err := references(&content); err == nil {
				t.Fatal(raw)
			}
		}
	}
}

func TestCursorScope(t *testing.T) {
	c, err := cursorCipher(make([]byte, 32))
	if err != nil {
		t.Fatal(err)
	}
	q := (&Server{cursors: c, now: time.Now}).query(t.Context(), nil, 1)
	cursor := q.cursor("feed/0", 7, "key")
	if n, k, err := q.parseCursor("feed/0", cursor); err != nil || n != 7 || k != "key" {
		t.Fatal(n, k, err)
	}
	if _, _, err := q.parseCursor("feed/2", cursor); err == nil {
		t.Fatal("cross-feed cursor")
	}
	if _, _, err := q.parseCursor("feed/0", cursor+"x"); err == nil {
		t.Fatal("tampered cursor")
	}
	q.viewer = 2
	if _, _, err := q.parseCursor("feed/0", cursor); err == nil {
		t.Fatal("cross-account cursor")
	}
}
