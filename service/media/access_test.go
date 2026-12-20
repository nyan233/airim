package media

import (
	"bytes"
	"errors"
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
	upload, err := s.BeginUpload(owner, &pb.BeginUploadRequest{
		RequestId: "test-file", Size: int64(len(data)), Mode: pb.Mode_MODE_CLIENT_ENCRYPTED, MediaType: "application/octet-stream",
	})
	if err != nil {
		t.Fatal(err)
	}
	id := upload.Asset.ResourceId
	chunk := &pb.UploadChunkRequest{ResourceId: id, Data: data}
	finish := &pb.CompleteUploadRequest{ResourceId: id}
	_, err = s.UploadChunk(other, chunk)
	denied(err, pb.ErrorCode_MEDIA_FORBIDDEN)
	if _, err = s.UploadChunk(owner, chunk); err != nil {
		t.Fatal(err)
	}
	_, err = s.CompleteUpload(other, finish)
	denied(err, pb.ErrorCode_MEDIA_FORBIDDEN)
	if _, err = s.CompleteUpload(owner, finish); err != nil {
		t.Fatal(err)
	}
	direct := &pb.DownloadRequest{ResourceId: id}
	got, err := s.DownloadChunk(owner, &pb.DownloadChunkRequest{Resource: direct})
	if err != nil || !bytes.Equal(got.GetData(), data) {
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
		_, err = s.DownloadChunk(owner, &pb.DownloadChunkRequest{Resource: req})
		denied(err, pb.ErrorCode_MEDIA_INVALID_ARGUMENT)
	}
	_, err = s.Get(other, direct)
	denied(err, pb.ErrorCode_MEDIA_FORBIDDEN)
	_, err = s.DownloadChunk(other, &pb.DownloadChunkRequest{Resource: direct})
	denied(err, pb.ErrorCode_MEDIA_FORBIDDEN)
}
