package media

import (
	"bytes"
	"context"
	"crypto/sha256"
	"errors"
	"fmt"
	"image"
	"image/jpeg"
	"image/png"
	"testing"

	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/filetransfer"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
)

// The encrypted original and the public JPEG have different storage grants.
type thumbnailStore struct {
	*testStore
	preview *testStore
	request string
	confirm bool
}

func (o *thumbnailStore) ApplyUpload(ctx context.Context, r *sp.ApplyUploadRequest) (*sp.ApplyUploadResponse, error) {
	if r.RequestId != o.request || r.Purpose != "thumbnail" || r.MediaType != "image/jpeg" || !r.Internal {
		return nil, errors.New("unexpected thumbnail request")
	}
	if o.preview.size != 0 {
		if r.ExpectedBytes != o.preview.size {
			return nil, errors.New("retry changed size")
		}
		return &sp.ApplyUploadResponse{UploadId: testUploadID}, nil
	}
	return o.preview.ApplyUpload(ctx, r)
}

func (o *thumbnailStore) ConfirmUpload(ctx context.Context, r *sp.UploadRequest) (*sp.UploadResult, error) {
	if !o.confirm {
		return &sp.UploadResult{State: "assembling"}, nil
	}
	result, err := o.preview.ConfirmUpload(ctx, r)
	result.FileUrl = "https://objects.test/thumb/new.file"
	return result, err
}

func TestRebuildThumbnails(t *testing.T) {
	dbtest.Isolate(t)
	ctx := t.Context()
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	var buf bytes.Buffer
	if err := png.Encode(&buf, image.NewGray(image.Rect(0, 0, 600, 900))); err != nil {
		t.Fatal(err)
	}
	row := model.Asset{
		Id: "a_00000000000000000000000000000001", OwnerId: 1, RequestId: "original", UploadId: "original-upload",
		Purpose: "file", Ready: true, State: "ready", Mode: int64(pb.Mode_MODE_SERVER_ENCRYPTED), KeyId: "k1",
		MediaType: "image/png", Size: int64(buf.Len()), Width: 600, Height: 900,
		FileSha256: fmt.Sprintf("%x", sha256.Sum256(buf.Bytes())), ThumbnailUrl: "https://objects.test/thumb/old.file",
	}
	store := &thumbnailStore{testStore: attachStore(t, s), preview: attachStore(t, &Server{}), request: "thumb-v2-" + row.Id}
	s.storage = store
	key := filetransfer.NewKey()
	row.SealedKey = filetransfer.Seal(s.cipher, "media/"+row.Id, append(append(key.Key, key.Prefix...), key.Context...))
	ciphertext, err := key.Transform(row.Size, 0, buf.Bytes(), false)
	if err != nil {
		t.Fatal(err)
	}
	store.data = bytes.Clone(ciphertext)
	if _, err := s.db.Insert(ctx, &row); err != nil {
		t.Fatal(err)
	}
	for i, change := range []func(*model.Asset){
		func(a *model.Asset) { a.Mode = int64(pb.Mode_MODE_CLIENT_ENCRYPTED) },
		func(a *model.Asset) { a.Purpose = "avatar" },
		func(a *model.Asset) { a.Purpose = "cover" },
		func(a *model.Asset) { a.MediaType = "video/mp4" },
		func(a *model.Asset) { a.ThumbnailUrl = "" },
		func(a *model.Asset) { a.Ready = false },
		func(a *model.Asset) { a.Size = maxPreviewBytes + 1 },
	} {
		other := row
		other.Id = fmt.Sprintf("a_%032x", i+2)
		other.RequestId, other.UploadId = other.Id, other.Id
		change(&other)
		if _, err := s.db.Insert(ctx, &other); err != nil {
			t.Fatal(err)
		}
	}
	check := func(want model.Asset) {
		t.Helper()
		got, err := findAsset(ctx, s.db, row.Id)
		if err != nil || *got != want {
			t.Fatalf("unexpected file metadata after rebuild: %v", err)
		}
	}
	if err := (ThumbnailBatch{Limit: 32}).Run(ctx); err != nil {
		t.Fatal(err)
	}
	batch := ThumbnailBatch{Limit: 32, Apply: true, After: row.Id}
	if err := s.rebuildThumbnails(ctx, batch); err != nil || store.reads != 0 {
		t.Fatal("dry run or excluded rows fetched an original", err)
	}
	batch.After = ""
	store.data[0] ^= 1
	if err := s.rebuildThumbnails(ctx, batch); !errors.Is(err, badFile) || store.preview.size != 0 {
		t.Fatal("corrupt original accepted", err)
	}
	check(row)
	store.data[0] ^= 1
	if err := s.rebuildThumbnails(ctx, batch); err == nil {
		t.Fatal("unconfirmed thumbnail accepted")
	}
	check(row)
	store.confirm = true
	batch.ID = row.Id
	if err := s.rebuildThumbnails(ctx, batch); err != nil {
		t.Fatal(err)
	}
	want := row
	want.ThumbnailUrl = "https://objects.test/thumb/new.file"
	check(want)
	for _, candidate := range []model.Asset{row, want} {
		if changed, err := s.rebuildThumbnail(ctx, &candidate); changed || err != nil {
			t.Fatal("stale snapshot or retry replaced a current thumbnail", err)
		}
	}
	check(want)
	cfg, err := jpeg.DecodeConfig(bytes.NewReader(store.preview.data))
	if err != nil || cfg.Width != 341 || cfg.Height != 512 || !bytes.Equal(store.data, ciphertext) {
		t.Fatal("bad preview or modified original", err)
	}
}
