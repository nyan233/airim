package main

import (
	"bytes"
	"context"
	"crypto/aes"
	"crypto/cipher"
	"errors"
	"fmt"
	"io"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/config"
	"github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/service/storage/client/pb"
	json "github.com/nyan233/jjs-go"
)

type memoryRepo map[string][]byte

func (r memoryRepo) create(ctx context.Context, m *manifest) error {
	r[m.ID], _ = json.Marshal(m)
	return nil
}
func (r memoryRepo) find(ctx context.Context, id, op string) (*manifest, error) {
	for k, b := range r {
		var m manifest
		if err := json.Unmarshal(b, &m); err != nil {
			return nil, err
		}
		if k == id || op == m.Scope+"/"+m.Request {
			return &m, nil
		}
	}
	return nil, nil
}
func (r memoryRepo) save(ctx context.Context, m *manifest, event string) error {
	old, _ := r.find(ctx, m.ID, "")
	if old == nil || old.Revision != m.Revision {
		return errChanged
	}
	m.Revision++
	return r.create(ctx, m)
}
func (r memoryRepo) due(ctx context.Context, expired bool, now int64, cursor position) ([]position, error) {
	var ids []position
	for id := range r {
		m, _ := r.find(ctx, id, "")
		if id > cursor.ID && (expired && m.State == "uploading" && m.Deadline <= now && m.Uploaded < m.Expected || !expired && m.NextCheck > 0 && m.NextCheck <= now) {
			ids = append(ids, position{ID: id})
		}
	}
	return ids, nil
}

type fakeOrigin struct {
	objects             map[string][]byte
	parts               map[int32][]byte
	failHead, loseReply bool
	aborted             bool
}

func (o *fakeOrigin) put(ctx context.Context, k string, b []byte, mt string) error {
	o.objects[k] = b
	if o.loseReply {
		return io.ErrUnexpectedEOF
	}
	return nil
}
func (o *fakeOrigin) get(ctx context.Context, k, span string) (io.ReadCloser, error) {
	b := o.objects[k]
	if span != "" {
		start, end, _ := byteRange(span, int64(len(b)))
		b = b[start : end+1]
	}
	return io.NopCloser(bytes.NewReader(b)), nil
}
func (o *fakeOrigin) head(ctx context.Context, k string) (int64, error) {
	if o.failHead {
		return 0, context.DeadlineExceeded
	}
	b, ok := o.objects[k]
	if !ok {
		return 0, absent
	}
	return int64(len(b)), nil
}
func (o *fakeOrigin) remove(ctx context.Context, k string) error            { delete(o.objects, k); return nil }
func (o *fakeOrigin) start(context.Context, string, string) (string, error) { return "mp", nil }
func (o *fakeOrigin) part(ctx context.Context, k, id string, n int32, b []byte) (string, error) {
	o.parts[n] = b
	return fmt.Sprint(n), nil
}
func (o *fakeOrigin) list(context.Context, string, string) ([]receipt, error) { return nil, absent }
func (o *fakeOrigin) finish(ctx context.Context, k, id string, parts []receipt) error {
	for _, p := range parts {
		o.objects[k] = append(o.objects[k], o.parts[p.Number]...)
	}
	return nil
}
func (o *fakeOrigin) abort(context.Context, string, string) error { o.aborted = true; return nil }
func testServer(t *testing.T, repo repository) (*Server, *fakeOrigin, *time.Time) {
	t.Helper()
	block, _ := aes.NewCipher(make([]byte, 32))
	a, _ := cipher.NewGCMWithRandomNonce(block)
	s, e := newServer(repo, "https://files.example.test/base", "test-apply", "test-admin", a)
	if e != nil {
		t.Fatal(e)
	}
	now := time.Now().Truncate(time.Second)
	s.now = func() time.Time { return now }
	c := ObjectStorageConfig{Routes: map[string]string{"im": "local-im", "admin": "local-admin"}, Targets: map[string]target{
		"local-im":    {Scope: "im", Provider: "seaweedfs", Bucket: "airim-im", Region: "us-east-1", Endpoint: "http://seaweedfs:8333", Access: "example", Secret: "example-secret"},
		"local-admin": {Scope: "admin", Provider: "s3", Bucket: "airim-admin", Region: "us-east-1", Access: "example", Secret: "example-secret"}}}
	if err := c.prepare(ObjectStorageConfig{}, a); err != nil {
		t.Fatal(err)
	}
	s.snapshot = func() config.Snapshot[ObjectStorageConfig] {
		return config.Snapshot[ObjectStorageConfig]{Value: c, Version: 1, Present: true}
	}
	o := &fakeOrigin{objects: map[string][]byte{}, parts: map[int32][]byte{}}
	s.connections.Store("local-im", o)
	s.connections.Store("local-admin", o)
	return s, o, &now
}
func request(s *Server, method, link, auth, span string, b []byte) *httptest.ResponseRecorder {
	r := httptest.NewRequest(method, link, bytes.NewReader(b))
	if auth != "" {
		r.Header.Set("Authorization", auth)
	}
	if span != "" {
		r.Header.Set("Range", span)
	}
	w := httptest.NewRecorder()
	s.routes().ServeHTTP(w, r)
	return w
}
func apply(t *testing.T, s *Server, id string, n int64) *pb.ApplyUploadResponse {
	t.Helper()
	g, e := s.ApplyUpload(t.Context(), &pb.ApplyUploadRequest{RequestId: id, Scope: "im", Purpose: "file", ExpectedBytes: n, MediaType: "application/octet-stream", ApplyToken: s.applySecret})
	if e != nil {
		t.Fatal(e)
	}
	return g
}
func lookupRequest(s *Server, g *pb.ApplyUploadResponse) *pb.UploadRequest {
	return &pb.UploadRequest{UploadId: g.UploadId, Scope: "im", ApplyToken: s.applySecret}
}
func send(s *Server, p *pb.Part, b []byte) int {
	return request(s, "PUT", p.UploadUrl, p.Authorization, "", b).Code
}
func testUpload(t *testing.T, repo repository) {
	s, o, now := testServer(t, repo)
	ctx := t.Context()
	if _, err := s.ApplyUpload(ctx, &pb.ApplyUploadRequest{}); err == nil {
		t.Fatal("missing scope credential accepted")
	}
	g := apply(t, s, "file-test", 3)
	p := g.Parts[0]
	if send(s, p, []byte("ab")) != 400 || send(s, p, []byte("abcd")) != 400 || request(s, "PUT", p.UploadUrl, "", "", []byte("abc")).Code != 403 {
		t.Fatal("invalid length or grant accepted")
	}
	snap := s.snapshot()
	snap.Value.Routes["im"] = "new-im"
	if send(s, p, []byte("abc")) != 201 || send(s, p, []byte("xyz")) != 409 {
		t.Fatal("one-time upload failed")
	}
	m, e := repo.find(ctx, g.UploadId, "")
	if e != nil || m.State != "confirmed" || m.Uploaded != 3 || m.Target != "local-im" || len(o.objects) != 1 {
		t.Fatalf("confirmation missing: %v", e)
	}
	*now = now.Add(48 * time.Hour)
	if err := s.sweep(ctx, true); err != nil {
		t.Fatal(err)
	}
	r, e := s.ConfirmUpload(ctx, lookupRequest(s, g))
	if e != nil || r.DownloadKey == "" {
		t.Fatal(e)
	}
	again, e := s.ConfirmUpload(ctx, lookupRequest(s, g))
	if e != nil || r.DownloadKey != again.DownloadKey {
		t.Fatal("unstable key")
	}
	header := "Bearer " + r.DownloadKey
	if request(s, "GET", r.FileUrl, "", "", nil).Code != 403 || request(s, "GET", r.FileUrl+"?download_key=x", header, "", nil).Code == 200 {
		t.Fatal("header bypass")
	}
	w := request(s, "GET", r.FileUrl, header, "bytes=1-2", nil)
	if w.Code != 206 || w.Body.String() != "bc" {
		t.Fatalf("range: %d", w.Code)
	}
	if _, e = s.DeleteObject(ctx, lookupRequest(s, g)); e != nil {
		t.Fatal(e)
	}
	if request(s, "GET", r.FileUrl, header, "", nil).Code != 404 {
		t.Fatal("deleted URL readable")
	}
	if e = s.sweep(ctx, false); e != nil || len(o.objects) != 0 {
		t.Fatal("delete failed", e)
	}
}
func TestUploadPersistsAndRetries(t *testing.T) { testUpload(t, memoryRepo{}) }
func TestPostgresUpload(t *testing.T) {
	dbtest.Isolate(t)
	db, e := database.Open(t.Context())
	if e != nil {
		t.Fatal(e)
	}
	defer db.Close()
	bus := new(uploadBus)
	repo := newPostgres(db, bus)
	if e = repo.init(t.Context()); e != nil {
		t.Fatal(e)
	}
	testUpload(t, repo)
	rows, e := db.QueryRaw(t.Context(), "SELECT kind FROM storage_upload_outbox")
	if e != nil || len(rows.Rows) != 0 || len(bus.events) != 1 || bus.events[0].EventType != "storage.uploaded" {
		t.Fatal("unexpected MQ handoff", e, bus.events)
	}
}
func TestDeadlineAndMissingReply(t *testing.T) {
	s, o, now := testServer(t, memoryRepo{})
	ctx := t.Context()
	first := apply(t, s, "partial-1", partSize+1)
	never := apply(t, s, "never-001", 3)
	data := make([]byte, partSize)
	if send(s, first.Parts[0], data) != 201 || send(s, first.Parts[0], data) != 409 {
		t.Fatal("part replay")
	}
	*now = now.Add(24*time.Hour - time.Second)
	last := apply(t, s, "partial-1", partSize+1)
	if last.ExpiresAt != first.UploadDeadline || last.UploadId != first.UploadId || !last.Parts[0].Uploaded {
		t.Fatal("retry changed progress or deadline")
	}
	full := apply(t, s, "lost-ack1", 3)
	o.loseReply = true
	if send(s, full.Parts[0], []byte("abc")) != 503 {
		t.Fatal("expected ambiguous write")
	}
	*now = now.Add(time.Second)
	if send(s, last.Parts[1], []byte("x")) != 410 {
		t.Fatal("late part accepted")
	}
	r, e := s.ConfirmUpload(ctx, lookupRequest(s, first))
	if e != nil || r.State != "expired" || r.UploadedBytes != partSize || o.aborted {
		t.Fatal("logical expiry", e)
	}
	*now = now.Add(24 * time.Hour)
	o.failHead = true
	if e = s.sweep(ctx, true); e != nil {
		t.Fatal(e)
	}
	m, _ := s.repo.find(ctx, full.UploadId, "")
	if m.State != "uploading" || m.Pending == nil {
		t.Fatal("uncertain object expired")
	}
	o.failHead = false
	*now = now.Add(3 * time.Minute)
	if e = s.sweep(ctx, false); e != nil {
		t.Fatal(e)
	}
	if !o.aborted {
		t.Fatal("multipart not aborted")
	}
	for _, v := range []*pb.ApplyUploadResponse{first, never} {
		m, _ := s.repo.find(ctx, v.UploadId, "")
		if m.State != "expired" {
			t.Fatal("not expired")
		}
	}
	r, e = s.ConfirmUpload(ctx, lookupRequest(s, full))
	if e != nil || r.State != "confirmed" {
		t.Fatal("lost reply was not recovered", e)
	}
}
func TestPartsAndConfiguration(t *testing.T) {
	s, o, _ := testServer(t, memoryRepo{})
	g := apply(t, s, "parts-001", partSize+1)
	if send(s, g.Parts[1], []byte("z")) != 201 || send(s, g.Parts[0], bytes.Repeat([]byte("x"), partSize)) != 201 {
		t.Fatal("out-of-order parts")
	}
	m, _ := s.repo.find(t.Context(), g.UploadId, "")
	if m.State != "confirmed" || len(o.objects[m.Key]) != partSize+1 || o.objects[m.Key][partSize] != 'z' {
		t.Fatal("merge failed")
	}
	c := s.snapshot().Value
	public, _ := c.public()
	if strings.Contains(public, "example-secret") || strings.Contains(public, c.Targets["local-im"].Credentials.Sealed) {
		t.Fatal("credential disclosed")
	}
	c.Routes["im"] = "local-admin"
	if !errors.Is(c.validate(s.envelope), invalidConfig) {
		t.Fatal("cross-scope route accepted")
	}
}

func TestAdminAndPrivateAreIsolated(t *testing.T) {
	s, _, _ := testServer(t, memoryRepo{})
	ctx := t.Context()
	r := &pb.ApplyUploadRequest{Scope: "admin", Purpose: "public", RequestId: "admin-public", ExpectedBytes: 3, MediaType: "text/plain", ApplyToken: s.applySecret}
	if _, e := s.ApplyUpload(ctx, r); e == nil {
		t.Fatal("IM scope wrote to admin")
	}
	r.ApplyToken = s.adminSecret
	grant, e := s.ApplyUpload(ctx, r)
	if e != nil {
		t.Fatal(e)
	}
	priv := apply(t, s, "private-1", 3)
	if request(s, "PUT", grant.Parts[0].UploadUrl, priv.Parts[0].Authorization, "", []byte("abc")).Code != 403 {
		t.Fatal("cross-file write")
	}
	if send(s, grant.Parts[0], []byte("abc")) != 201 {
		t.Fatal("write failed")
	}
	out, e := s.ConfirmUpload(ctx, &pb.UploadRequest{Scope: "admin", UploadId: grant.UploadId, ApplyToken: s.adminSecret})
	if e != nil || out.DownloadKey != "" || request(s, "GET", out.FileUrl, "", "", nil).Body.String() != "abc" {
		t.Fatal("public read failed", e)
	}
	var c ObjectStorageConfig
	doc := []byte(`{"routes":{"im":"new-oss","admin":"local-admin"},"targets":{"new-oss":{"scope":"im","provider":"oss","region":"cn-hangzhou","bucket":"new-bucket","access_key":"fixture","secret_key":"test-only"}}}`)
	if e = json.Unmarshal(doc, &c); e != nil {
		t.Fatal(e)
	}
	if e = c.prepare(s.snapshot().Value, s.envelope); e != nil {
		t.Fatal(e)
	}
	b, e := json.Marshal(c)
	if e != nil || bytes.Contains(b, []byte("test-only")) || len(c.Targets) != 3 {
		t.Fatal("invalid sealed configuration")
	}
	var loaded ObjectStorageConfig
	if e = json.Unmarshal(b, &loaded); e != nil || loaded.validate(s.envelope) != nil {
		t.Fatal("configuration does not round trip", e)
	}
	copy := loaded.Targets["new-oss"]
	copy.Bucket = "another-bucket"
	loaded.Targets["new-oss"] = copy
	if loaded.validate(s.envelope) == nil {
		t.Fatal("credential valid for different bucket")
	}
}

func TestRouteSwitchPreservesFilesAndOpenUploads(t *testing.T) {
	ctx := t.Context()
	s, old, _ := testServer(t, memoryRepo{})
	ready := apply(t, s, "before-switch", 3)
	if send(s, ready.Parts[0], []byte("one")) != 201 {
		t.Fatal("original upload")
	}
	first, err := s.ConfirmUpload(ctx, lookupRequest(s, ready))
	if err != nil {
		t.Fatal(err)
	}
	active := apply(t, s, "during-switch", partSize+1)
	if send(s, active.Parts[1], []byte("x")) != 201 {
		t.Fatal("tail part")
	}
	c := ObjectStorageConfig{
		Routes:  map[string]string{"im": "other-im", "admin": "local-admin"},
		Targets: map[string]target{"other-im": {Scope: "im", Provider: "cos", Region: "ap-guangzhou", Bucket: "airim-im-1234567890", Access: "test", Secret: "test-only"}},
	}
	if err = c.prepare(s.snapshot().Value, s.envelope); err != nil {
		t.Fatal(err)
	}
	other := &fakeOrigin{objects: map[string][]byte{}, parts: map[int32][]byte{}}
	s.connections.Store("other-im", other)
	s.snapshot = func() config.Snapshot[ObjectStorageConfig] {
		return config.Snapshot[ObjectStorageConfig]{Value: c, Version: 2, Present: true}
	}

	resumed := apply(t, s, "during-switch", partSize+1)
	if resumed.UploadId != active.UploadId || !resumed.Parts[1].Uploaded || send(s, resumed.Parts[0], make([]byte, partSize)) != 201 {
		t.Fatal("in-progress task did not resume on original target")
	}
	current := apply(t, s, "after-switch", 3)
	if send(s, current.Parts[0], []byte("two")) != 201 || len(old.objects) != 2 || len(other.objects) != 1 {
		t.Fatal("wrong target selected")
	}
	again, err := s.ConfirmUpload(ctx, lookupRequest(s, ready))
	if err != nil || first.FileUrl != again.FileUrl || first.DownloadKey == "" || first.DownloadKey != again.DownloadKey {
		t.Fatal("original URL or download header changed", err)
	}
	w := request(s, "GET", first.FileUrl, "Bearer "+first.DownloadKey, "", nil)
	if w.Code != 200 || w.Body.String() != "one" {
		t.Fatal("old file no longer readable")
	}
	if _, err = s.DeleteObject(ctx, lookupRequest(s, ready)); err != nil {
		t.Fatal(err)
	}
	if err = s.sweep(ctx, false); err != nil || len(old.objects) != 1 || len(other.objects) != 1 {
		t.Fatal("delete targeted the wrong bucket", err)
	}
}
