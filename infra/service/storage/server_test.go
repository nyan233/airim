package main

import (
	"bytes"
	"context"
	"crypto/aes"
	"crypto/cipher"
	"errors"
	"fmt"
	"io"
	"net/url"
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
		var start, end int
		fmt.Sscanf(span, "bytes=%d-%d", &start, &end)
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
func (o *fakeOrigin) publish(ctx context.Context, m *manifest) error {
	o.objects[m.publicKey()] = o.objects[m.Key]
	return nil
}
func (o *fakeOrigin) unpublish(ctx context.Context, m *manifest) error {
	delete(o.objects, m.publicKey())
	return nil
}
func (o *fakeOrigin) list(context.Context, string, string) ([]receipt, error) {
	if o.aborted {
		return nil, absent
	}
	var out []receipt
	for i, b := range o.parts {
		out = append(out, receipt{Number: i, Size: int64(len(b)), ETag: fmt.Sprint(i)})
	}
	return out, nil
}
func (o *fakeOrigin) finish(ctx context.Context, k, id string, parts []receipt) error {
	for _, p := range parts {
		o.objects[k] = append(o.objects[k], o.parts[p.Number]...)
	}
	clear(o.parts)
	if o.loseReply {
		return io.ErrUnexpectedEOF
	}
	return nil
}
func (o *fakeOrigin) abort(context.Context, string, string) error { o.aborted = true; return nil }
func testServer(t *testing.T, repo repository) (*Server, *fakeOrigin, *time.Time) {
	t.Helper()
	block, _ := aes.NewCipher(make([]byte, 32))
	a, _ := cipher.NewGCMWithRandomNonce(block)
	s, e := newServer(repo, "https://objects.example.test", "test-apply", "test-admin", a)
	if e != nil {
		t.Fatal(e)
	}
	s.read = signingIdentity{"read", "test-read"}
	s.write = signingIdentity{"write", "test-write"}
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
func testUpload(t *testing.T, repo repository) {
	ctx := t.Context()
	s, o, now := testServer(t, repo)
	g := apply(t, s, "private-file", partSize+1)
	r := lookupRequest(s, g)
	if _, err := s.PresignDownload(ctx, r); err == nil {
		t.Fatal("read pending file")
	}
	if len(g.Parts) != 2 {
		t.Fatal("part count")
	}
	u, err := url.Parse(g.Parts[0].UploadUrl)
	if err != nil || u.Host != "objects.example.test" || u.Query().Get("partNumber") != "1" || u.Query().Get("uploadId") != "mp" || !strings.HasPrefix(u.Query().Get("X-Amz-Credential"), "write/") || u.Query().Get("X-Amz-Signature") == "" {
		t.Fatal("invalid multipart grant")
	}
	o.parts[2] = []byte{1}
	retry := apply(t, s, "private-file", partSize+1)
	if retry.UploadId != g.UploadId || retry.Parts[1].Etag != "2" || retry.Parts[1].UploadUrl != "" || retry.Parts[0].Uploaded {
		t.Fatal("resume failed")
	}
	if res, e := s.ConfirmUpload(ctx, r); e != nil || res.State != "uploading" || res.UploadedBytes != 1 {
		t.Fatal("partial upload", e)
	}
	o.parts[1] = []byte{2}
	if _, err := s.ConfirmUpload(ctx, r); err == nil {
		t.Fatal("wrong size accepted")
	}
	o.parts[1] = make([]byte, partSize)
	r.Etags = []string{"wrong", "2"}
	if _, err := s.ConfirmUpload(ctx, r); err == nil {
		t.Fatal("wrong etag accepted")
	}
	r.Etags = []string{"1", "2"}
	for range 2 {
		if res, e := s.ConfirmUpload(ctx, r); e != nil || res.State != "confirmed" || res.FileUrl != "" {
			t.Fatal("confirmation", e)
		}
	}
	d, e := s.PresignDownload(ctx, r)
	if e != nil || d.ExpiresAt != now.Unix()+60 {
		t.Fatal("download expiry", e)
	}
	v, _ := url.Parse(d.Url)
	if v.Path != u.Path || v.Host != u.Host || v.Query().Get("X-Amz-Expires") != "60" || !strings.HasPrefix(v.Query().Get("X-Amz-Credential"), "read/") {
		t.Fatal("download grant")
	}
	r.Internal = true
	if d, e = s.PresignDownload(ctx, r); e != nil || !strings.HasPrefix(d.Url, "http://seaweedfs:8333/airim-im/") {
		t.Fatal("internal endpoint", e)
	}
	r.ApplyToken = s.adminSecret
	if _, e = s.PresignDownload(ctx, r); e == nil {
		t.Fatal("scope bypass")
	}
	r.ApplyToken = s.applySecret
	if _, e = s.DeleteObject(ctx, r); e != nil {
		t.Fatal(e)
	}
	if _, e = s.PresignDownload(ctx, r); e == nil {
		t.Fatal("read deleted file")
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
	ctx := t.Context()
	s, o, now := testServer(t, memoryRepo{})
	r := lookupRequest(s, apply(t, s, "lost-reply", 3))
	o.parts[1] = []byte("abc")
	o.loseReply = true
	if _, e := s.ConfirmUpload(ctx, r); !errors.Is(e, io.ErrUnexpectedEOF) {
		t.Fatal("expected lost reply", e)
	}
	*now = now.Add(3 * time.Minute)
	if e := s.sweep(ctx, false); e != nil {
		t.Fatal(e)
	}
	if _, e := s.PresignDownload(ctx, r); e != nil {
		t.Fatal(e)
	}
	apply(t, s, "untouched", 3)
	*now = now.Add(25 * time.Hour)
	if e := s.sweep(ctx, true); e != nil {
		t.Fatal(e)
	}
	if e := s.sweep(ctx, false); e != nil || !o.aborted {
		t.Fatal("not aborted", e)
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
func TestProfileBackgroundOnlyPublishesItsPreview(t *testing.T) {
	s, origin, _ := testServer(t, memoryRepo{})
	ctx := t.Context()
	r := &pb.ApplyUploadRequest{Scope: "im", Purpose: "profile_background", RequestId: "profile-background", ExpectedBytes: 3, MediaType: "image/png", ApplyToken: s.applySecret}
	if _, err := s.ApplyUpload(ctx, r); err == nil {
		t.Fatal("plaintext profile background accepted")
	}
	r.MediaType = "application/octet-stream"
	grant, err := s.ApplyUpload(ctx, r)
	if err != nil {
		t.Fatal(err)
	}
	origin.parts[1] = []byte("abc")
	out, err := s.ConfirmUpload(ctx, lookupRequest(s, grant))
	if err != nil || out.State != "confirmed" || out.FileUrl != "" || len(origin.objects) != 1 {
		t.Fatalf("background original must stay private: %v %v", out, err)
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
	o, _ := s.connections.Load("local-admin")
	origin := o.(*fakeOrigin)
	origin.parts[1] = []byte("abc")
	req := &pb.UploadRequest{Scope: "admin", UploadId: grant.UploadId, ApplyToken: s.adminSecret}
	out, e := s.ConfirmUpload(ctx, req)
	if e != nil || out.FileUrl != "https://objects.example.test/airim-public/admin/"+grant.UploadId+".file" || len(origin.objects) != 2 {
		t.Fatal("public copy failed", e)
	}
	if _, e = s.PresignDownload(ctx, req); e == nil {
		t.Fatal("signed staging object")
	}
	if _, e = s.DeleteObject(ctx, req); e != nil {
		t.Fatal(e)
	}
	if e = s.sweep(ctx, false); e != nil || len(origin.objects) != 0 {
		t.Fatal("copy cleanup failed", e)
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
	old.parts[1] = []byte("one")
	if _, err := s.ConfirmUpload(ctx, lookupRequest(s, ready)); err != nil {
		t.Fatal(err)
	}
	active := apply(t, s, "during-switch", partSize+1)
	old.parts[2] = []byte("x")
	var err error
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
	if resumed.UploadId != active.UploadId || !resumed.Parts[1].Uploaded {
		t.Fatal("in-progress task changed target")
	}
	current := apply(t, s, "after-switch", 3)
	other.parts[1] = []byte("two")
	if _, err = s.ConfirmUpload(ctx, lookupRequest(s, current)); err != nil || len(other.objects) != 1 {
		t.Fatal("wrong target", err)
	}
	if first, e := s.PresignDownload(ctx, lookupRequest(s, ready)); e != nil || !strings.Contains(first.Url, "/airim-im/") {
		t.Fatal("original file unavailable", e)
	}
	if _, err = s.DeleteObject(ctx, lookupRequest(s, ready)); err != nil {
		t.Fatal(err)
	}
	if err = s.sweep(ctx, false); err != nil || len(old.objects) != 0 || len(other.objects) != 1 {
		t.Fatal("wrong deletion", err)
	}
}
