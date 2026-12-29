package media

import (
	"bytes"
	"context"
	"image"
	"image/jpeg"
	"image/png"
	"testing"

	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/filetransfer"
	"github.com/nyan233/airim/infra/rpc"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/media/client/pb"
)

type backgroundStore struct {
	*testStore
	preview   *thumbnailStore
	published bool
}

func (s *backgroundStore) ApplyUpload(ctx context.Context, req *sp.ApplyUploadRequest) (*sp.ApplyUploadResponse, error) {
	if req.Purpose == "thumbnail" {
		s.published = true
		return s.preview.ApplyUpload(ctx, req)
	}
	return s.testStore.ApplyUpload(ctx, req)
}
func (s *backgroundStore) ConfirmUpload(ctx context.Context, req *sp.UploadRequest) (*sp.UploadResult, error) {
	if s.published {
		return s.preview.ConfirmUpload(ctx, req)
	}
	return s.testStore.ConfirmUpload(ctx, req)
}

func TestProfileBackgroundUpload(t *testing.T) {
	dbtest.Isolate(t)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	var content bytes.Buffer
	if err = png.Encode(&content, image.NewGray(image.Rect(0, 0, 1500, 600))); err != nil {
		t.Fatal(err)
	}
	store := &backgroundStore{testStore: attachStore(t, s), preview: &thumbnailStore{preview: attachStore(t, &Server{}), confirm: true}}
	s.storage = store
	req := &pb.BeginUploadRequest{Purpose: "profile_background", RequestId: "profile-background", Size: int64(content.Len()), MediaType: "image/png", Mode: pb.Mode_MODE_SERVER_ENCRYPTED}
	grant, err := s.PreUpload(ctx, req)
	if err != nil {
		t.Fatal(err)
	}
	id := grant.Asset.ResourceId
	store.preview.request = "profile-bg-v1-" + id
	key := filetransfer.Key{Key: grant.AesKey, Prefix: grant.Encryption.NoncePrefix, Context: grant.Encryption.ContextId}
	data, err := key.Transform(req.Size, 0, content.Bytes(), false)
	if err != nil {
		t.Fatal(err)
	}
	part := grant.Parts[0]
	if err = putPart(ctx, &sp.Part{UploadUrl: part.UploadUrl, Size: part.Size}, data); err != nil {
		t.Fatal(err)
	}
	if _, err = s.CompleteUpload(ctx, &pb.CompleteUploadRequest{ResourceId: id, UploadId: grant.UploadId}); err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		caller  string
		owner   int64
		allowed bool
	}{{"user", 1, true}, {"user", 2, false}, {"timeline", 1, false}, {"message", 1, false}} {
		reply, err := s.CheckAttachment(rpc.WithHeaders(ctx, rpc.Headers{FromService: tc.caller}), &pb.CheckAttachmentRequest{ResourceId: id, UserId: tc.owner})
		if tc.allowed != (err == nil) || tc.allowed && (reply.Asset.Purpose != req.Purpose || reply.Asset.ThumbnailUrl == "" || reply.Asset.FileUrl != "") {
			t.Fatalf("%+v: %v %v", tc, reply, err)
		}
	}
	image, err := jpeg.DecodeConfig(bytes.NewReader(store.preview.preview.data))
	if err != nil || image.Width != 1500 || image.Height != 600 {
		t.Fatalf("%v %v", image, err)
	}
}
