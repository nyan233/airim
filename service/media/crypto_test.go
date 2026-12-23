package media

import (
	"bytes"
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/sha256"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/filetransfer"
	"github.com/nyan233/airim/infra/rpc"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
)

func TestKeyBoundToFile(t *testing.T) {
	s := &Server{}
	attachStore(t, s)
	r := &model.Asset{Id: "a", KeyId: "k1", SealedKey: filetransfer.Seal(s.cipher, "media/a", make([]byte, 56))}
	if _, e := s.key(r); e != nil {
		t.Fatal(e)
	}
	r.Id = "b"
	if _, e := s.key(r); e == nil {
		t.Fatal("relocated key accepted")
	}
}

type testStore struct {
	mu    sync.Mutex
	base  string
	data  []byte
	size  int64
	reads int
}

func attachStore(t *testing.T, s *Server) *testStore {
	t.Helper()
	block, _ := aes.NewCipher(make([]byte, 32))
	s.cipher, _ = cipher.NewGCMWithRandomNonce(block)
	o := new(testStore)
	mux := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		o.mu.Lock()
		defer o.mu.Unlock()
		if r.Method == "PUT" && r.URL.Query().Get("grant") == "write" && r.Header.Get("Authorization") == "" {
			b, e := io.ReadAll(r.Body)
			if e != nil || int64(len(b)) != o.size {
				w.WriteHeader(400)
				return
			}
			o.data = b
			w.WriteHeader(201)
			return
		}
		if r.Method != "GET" || r.URL.Query().Get("grant") != "read" || r.Header.Get("Authorization") != "" {
			w.WriteHeader(403)
			return
		}
		o.reads++
		http.ServeContent(w, r, "data", time.Time{}, bytes.NewReader(o.data))
	}))
	o.base = mux.URL
	t.Cleanup(mux.Close)
	s.storage = o
	s.applyToken = "test-apply"
	return o
}

const testUploadID = "01010101010101010101010101010101"

func (o *testStore) ApplyUpload(ctx context.Context, r *sp.ApplyUploadRequest) (*sp.ApplyUploadResponse, error) {
	o.mu.Lock()
	defer o.mu.Unlock()
	o.size = r.ExpectedBytes
	return &sp.ApplyUploadResponse{State: "uploading", UploadId: testUploadID, UploadDeadline: time.Now().Add(24 * time.Hour).Unix(), Parts: []*sp.Part{{Number: 1, UploadUrl: o.base + "/bucket/file?grant=write", Size: o.size}}}, nil
}
func (o *testStore) ConfirmUpload(ctx context.Context, r *sp.UploadRequest) (*sp.UploadResult, error) {
	o.mu.Lock()
	defer o.mu.Unlock()
	if o.data == nil {
		return &sp.UploadResult{State: "uploading"}, nil
	}
	return &sp.UploadResult{State: "confirmed", UploadedBytes: int64(len(o.data))}, nil
}
func (o *testStore) PresignDownload(ctx context.Context, r *sp.UploadRequest) (*sp.DownloadResponse, error) {
	return &sp.DownloadResponse{Url: o.base + "/bucket/file?grant=read", ExpiresAt: time.Now().Unix() + 60}, nil
}
func (o *testStore) DeleteObject(ctx context.Context, r *sp.UploadRequest) (*sp.UploadResult, error) {
	o.mu.Lock()
	defer o.mu.Unlock()
	o.data = nil
	return &sp.UploadResult{State: "deleted"}, nil
}
func TestAutomaticConfirmation(t *testing.T) {
	dbtest.Isolate(t)
	s, err := NewFromEnv(t.Context())
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	o := attachStore(t, s)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1"})
	data := bytes.Repeat([]byte("ordinary chat file"), 20000)
	grant, err := s.PreUpload(ctx, &pb.BeginUploadRequest{RequestId: "preupload-test", Size: int64(len(data)), MediaType: "application/octet-stream", Mode: pb.Mode_MODE_SERVER_ENCRYPTED})
	if err != nil {
		t.Fatal(err)
	}
	key := filetransfer.Key{Key: grant.AesKey, Prefix: grant.Encryption.NoncePrefix, Context: grant.Encryption.ContextId}
	var b []byte
	for i, pos := uint32(0), 0; pos < len(data); i, pos = i+1, pos+filetransfer.PlainChunk {
		frame, e := key.Transform(int64(len(data)), i, data[pos:min(len(data), pos+filetransfer.PlainChunk)], false)
		if e != nil {
			t.Fatal(e)
		}
		b = append(b, frame...)
	}
	if int64(len(b)) != o.size || bytes.Equal(b, data) {
		t.Fatal("expected ciphertext length")
	}
	p := grant.Parts[0]
	if e := putPart(ctx, &sp.Part{Size: p.Size, UploadUrl: p.UploadUrl}, b); e != nil {
		t.Fatal(e)
	}
	s.startVerifiers(t.Context())
	for range 2 {
		ack, err := s.HandleStorage(rpc.WithHeaders(ctx, rpc.Headers{FromService: "mq"}), storageDelivery(testUploadID, "storage.uploaded"))
		if err != nil || ack.GetStatus() == nil || ack.Status.Code != 0 {
			t.Fatal("failed notification", ack, err)
		}
	}
	row, e := s.awaitVerification(ctx, grant.Asset.ResourceId)
	if e != nil || !row.Ready || row.FileSha256 != fmt.Sprintf("%x", sha256.Sum256(data)) {
		t.Fatal("file not auto-confirmed", e)
	}
	o.mu.Lock()
	reads := o.reads
	o.mu.Unlock()
	if reads != 1 {
		t.Fatalf("duplicate events triggered %d downloads", reads)
	}
	r, e := s.Get(ctx, &pb.DownloadRequest{ResourceId: row.Id})
	if e != nil || r.Asset.FileUrl != o.base+"/bucket/file?grant=read" || r.Asset.ExpiresAt <= time.Now().Unix() || !bytes.Equal(r.Asset.DecryptKey, key.Key) {
		t.Fatal("missing credentials", e)
	}
	if assetView(row).FileUrl != "" {
		t.Fatal("durable metadata contains a signed URL")
	}
}

func TestConcurrentConfirmationVerifiesOnce(t *testing.T) {
	dbtest.Isolate(t)
	s, err := NewFromEnv(t.Context())
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	o := attachStore(t, s)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1"})
	b := []byte{1, 2, 3, 4}
	g, err := s.PreUpload(ctx, &pb.BeginUploadRequest{RequestId: "concurrent-upload", Size: int64(len(b)), Mode: pb.Mode_MODE_CLIENT_ENCRYPTED, MediaType: "application/octet-stream"})
	if err != nil {
		t.Fatal(err)
	}
	id := g.Asset.FileId
	if err = putPart(ctx, &sp.Part{UploadUrl: g.Parts[0].UploadUrl, Size: g.Parts[0].Size}, b); err != nil {
		t.Fatal(err)
	}
	results := make(chan error, 8)
	for range cap(results) {
		go func() {
			completed, e := s.CompleteUpload(ctx, &pb.CompleteUploadRequest{ResourceId: id, UploadId: g.UploadId})
			if e == nil && !completed.GetAsset().GetReady() {
				e = fmt.Errorf("file did not become ready")
			}
			results <- e
		}()
	}
	for range cap(results) {
		if e := <-results; e != nil {
			t.Error(e)
		}
	}
	o.mu.Lock()
	defer o.mu.Unlock()
	if o.reads != 1 {
		t.Errorf("verified %d times", o.reads)
	}
}
