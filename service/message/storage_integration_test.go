//go:build integration

package message_test

import (
	"bytes"
	"image"
	"image/png"
	"io"
	"net/http"
	"testing"

	"github.com/nyan233/airim/infra/filetransfer"
	mp "github.com/nyan233/airim/service/media/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

func TestComposeAvatarUpload(t *testing.T) {
	g := composeGateway(t)
	user := register(t, g, "ci_avatar_user", "ci-avatar-device")
	var img bytes.Buffer
	if err := png.Encode(&img, image.NewRGBA(image.Rect(0, 0, 8, 8))); err != nil {
		t.Fatal(err)
	}
	data := img.Bytes()
	channel := &userpb.ApplyAvatarUploadResponse{}
	issue(t, g, "user/ApplyAvatarUpload", &userpb.ApplyAvatarUploadRequest{
		SessionToken: user.SessionToken, Size: int64(len(data)), MediaType: "image/png",
	}, channel)
	key := filetransfer.Key{Key: channel.AesKey, Prefix: channel.NoncePrefix, Context: channel.ContextId}
	encrypted, err := key.Transform(int64(len(data)), 0, data, false)
	if err != nil {
		t.Fatal(err)
	}
	req, err := http.NewRequestWithContext(t.Context(), http.MethodPut, channel.UploadUrl, bytes.NewReader(encrypted))
	if err != nil {
		t.Fatal("invalid upload URL")
	}
	req.Header.Set("Content-Type", "application/octet-stream")
	req.Header.Set("Authorization", channel.Authorization)
	res, err := g.http.Do(req)
	if err != nil {
		t.Fatal("could not upload to the storage HTTP endpoint")
	}
	defer res.Body.Close()
	if res.StatusCode != http.StatusCreated {
		t.Fatalf("storage upload returned HTTP %d", res.StatusCode)
	}
	issue(t, g, "user/SetAvatar", &userpb.SetAvatarRequest{SessionToken: user.SessionToken, AvatarFileId: channel.AvatarFileId}, &userpb.ProfileResponse{})
	profile := &userpb.ProfileResponse{}
	issue(t, g, "user/GetProfile", &userpb.GetProfileRequest{UserId: user.Profile.Id}, profile)
	if profile.GetProfile().GetAvatarFileId() != channel.AvatarFileId || profile.GetProfile().GetAvatarUrl() == "" {
		t.Fatal("invalid avatar reference")
	}
	view := &mp.AssetResponse{}
	issue(t, g, "media/Get", &mp.DownloadRequest{SessionToken: user.SessionToken, ResourceId: channel.AvatarFileId, AvatarUserId: user.Profile.Id}, view)
	fetch, err := http.NewRequestWithContext(t.Context(), http.MethodGet, view.Asset.FileUrl, nil)
	if err != nil {
		t.Fatal(err)
	}
	fetch.Header.Set("Authorization", view.Asset.DownloadAuth.Headers["Authorization"])
	object, err := g.http.Do(fetch)
	if err != nil {
		t.Fatal("could not read the avatar from storage")
	}
	defer object.Body.Close()
	got, err := io.ReadAll(object.Body)
	if err != nil {
		t.Fatal(err)
	}
	if object.StatusCode != http.StatusOK || !bytes.Equal(got, encrypted) {
		t.Fatalf("avatar download returned HTTP %d or different bytes", object.StatusCode)
	}
}
