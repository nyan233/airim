package media

import (
	"errors"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"testing"

	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/media/client/pb"
)

func TestMediaOwnerAndDownloadScope(t *testing.T) {
	dbtest.Isolate(t)
	s, err := NewFromEnv(t.Context())
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(s.Close)
	attachStore(t, s)
	owner := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1"})
	other := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "2", RBACKey: "im:2"})
	denied := func(err error, code pb.ErrorCode) {
		t.Helper()
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || remote.Source != ServiceName || remote.Code != int32(code) {
			t.Fatalf("expected media %v, got %v", code, err)
		}
	}
	data := []byte{0, 255, 3}
	upload, err := s.PreUpload(owner, &pb.BeginUploadRequest{
		RequestId: "test-file", Size: int64(len(data)), Mode: pb.Mode_MODE_CLIENT_ENCRYPTED, MediaType: "application/octet-stream",
	})
	if err != nil {
		t.Fatal(err)
	}
	id := upload.Asset.ResourceId
	finish := &pb.CompleteUploadRequest{ResourceId: id}
	p := upload.Parts[0]
	if err = putPart(owner, &sp.Part{UploadUrl: p.UploadUrl, Size: p.Size}, data); err != nil {
		t.Fatal(err)
	}
	_, err = s.CompleteUpload(other, finish)
	denied(err, pb.ErrorCode_MEDIA_FORBIDDEN)
	if _, err = s.CompleteUpload(owner, finish); err != nil {
		t.Fatal(err)
	}
	direct := &pb.DownloadRequest{ResourceId: id}
	got, err := s.Get(owner, direct)
	if err != nil || got.Asset.FileUrl == "" {
		t.Fatalf("owner download: %v", err)
	}
	for _, req := range []*pb.DownloadRequest{
		{ResourceId: id, MsgId: 1},
		{ResourceId: id, GroupId: "group"},
		{ResourceId: id, PeerId: 2, GroupId: "group", MsgId: 1},
		{ResourceId: id, PostId: "post", MsgId: 1},
	} {
		_, err := s.Get(owner, req)
		denied(err, pb.ErrorCode_MEDIA_INVALID_ARGUMENT)
	}
	_, err = s.Get(other, direct)
	denied(err, pb.ErrorCode_MEDIA_FORBIDDEN)
}
