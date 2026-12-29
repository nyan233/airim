package media

import (
	"bytes"
	"context"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/filetransfer"
	"github.com/nyan233/airim/infra/rpc"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	gp "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/media/client/pb"
	"image"
	"image/png"
	"testing"
)

type testAvatarGroup struct{ current string }

func (g *testAvatarGroup) CheckAccess(_ context.Context, r *gp.AccessRequest) (*gp.AccessResponse, error) {
	role := gp.Role_ROLE_MEMBER
	if r.UserId == 1 {
		role = gp.Role_ROLE_ADMIN
	}
	return &gp.AccessResponse{CanRead: r.GroupId == "room" && r.UserId <= 2, Role: role, AvatarFileId: g.current}, nil
}

type avatarStore struct {
	*testStore
	t *testing.T
}

func (s avatarStore) ApplyUpload(ctx context.Context, r *sp.ApplyUploadRequest) (*sp.ApplyUploadResponse, error) {
	s.t.Helper()
	if r.Scope != "im" || r.Purpose != "avatar" || r.MediaType != "application/octet-stream" {
		s.t.Fatal("unexpected public or unsupported storage purpose", r.Scope, r.Purpose)
	}
	return s.testStore.ApplyUpload(ctx, r)
}

func TestGroupAvatarRequiresCurrentMemberAndReference(t *testing.T) {
	dbtest.Isolate(t)
	s, err := NewFromEnv(t.Context())
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	room := new(testAvatarGroup)
	s.groups = room
	s.storage = avatarStore{attachStore(t, s), t}
	actor := func(id string) context.Context {
		return rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: id})
	}
	var data bytes.Buffer
	if err = png.Encode(&data, image.NewRGBA(image.Rect(0, 0, 1024, 1024))); err != nil {
		t.Fatal(err)
	}
	r := &pb.BeginUploadRequest{AvatarGroupId: "room", Purpose: "group_avatar", RequestId: "group-avatar-1", MediaType: "image/png", Mode: pb.Mode_MODE_SERVER_ENCRYPTED, Size: int64(data.Len())}
	if _, err = s.PreUpload(actor("2"), r); err == nil {
		t.Fatal("member uploaded group avatar")
	}
	grant, err := s.PreUpload(actor("1"), r)
	if err != nil {
		t.Fatal(err)
	}
	key := filetransfer.Key{Key: grant.AesKey, Prefix: grant.Encryption.NoncePrefix, Context: grant.Encryption.ContextId}
	frame, err := key.Transform(r.Size, 0, data.Bytes(), false)
	if err != nil {
		t.Fatal(err)
	}
	part := grant.Parts[0]
	if err = putPart(actor("1"), &sp.Part{Size: part.Size, UploadUrl: part.UploadUrl}, frame); err != nil {
		t.Fatal(err)
	}
	id := grant.Asset.ResourceId
	ack, err := s.CompleteUpload(actor("1"), &pb.CompleteUploadRequest{ResourceId: id, UploadId: grant.UploadId})
	if err != nil || !ack.Asset.Ready || ack.Asset.ThumbnailUrl != "" {
		t.Fatal("private avatar verification", err)
	}
	fromGroup := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "group"})
	for _, scope := range []string{"room", "another"} {
		_, err = s.CheckAttachment(fromGroup, &pb.CheckAttachmentRequest{ResourceId: id, UserId: 1, AvatarGroupId: scope})
		if (err == nil) != (scope == "room") {
			t.Fatal("group scope", scope, err)
		}
	}
	req := &pb.DownloadRequest{ResourceId: id, AvatarGroupId: "room"}
	if _, err = s.Get(actor("2"), req); err == nil {
		t.Fatal("unpublished avatar disclosed")
	}
	room.current = id
	if _, err = s.Get(actor("2"), req); err != nil {
		t.Fatal(err)
	}
	if _, err = s.Get(actor("3"), req); err == nil {
		t.Fatal("nonmember read avatar")
	}
	if _, err = s.Get(actor("1"), &pb.DownloadRequest{ResourceId: id}); err == nil {
		t.Fatal("unscoped owner read")
	}
	room.current = ""
	if _, err = s.Get(actor("2"), req); err == nil {
		t.Fatal("removed avatar still downloadable")
	}
}
