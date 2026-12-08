//go:build integration

package message_test

import (
	"bytes"
	"encoding/base64"
	"io"
	"net/http"
	"testing"

	userpb "github.com/nyan233/airim/service/user/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

func TestComposeAvatarUpload(t *testing.T) {
	g := composeGateway(t)
	user := register(t, g, "ci_avatar_user", "ci-avatar-device")
	png, err := base64.StdEncoding.DecodeString("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jNr0AAAAASUVORK5CYII=")
	if err != nil {
		t.Fatal(err)
	}
	channel := &userpb.ApplyAvatarUploadResponse{}
	issue(t, g, "user/ApplyAvatarUpload", &userpb.ApplyAvatarUploadRequest{
		SessionToken: user.SessionToken, Size: int64(len(png)), MediaType: "image/png",
	}, channel)
	req, err := http.NewRequestWithContext(t.Context(), http.MethodPost, channel.UploadUrl, bytes.NewReader(png))
	if err != nil {
		t.Fatal("invalid upload URL")
	}
	req.Header.Set("Content-Type", "image/png")
	res, err := g.http.Do(req)
	if err != nil {
		t.Fatal("could not upload to the storage HTTP endpoint")
	}
	defer res.Body.Close()
	if res.StatusCode != http.StatusCreated {
		t.Fatalf("storage upload returned HTTP %d", res.StatusCode)
	}
	body, err := io.ReadAll(res.Body)
	if err != nil {
		t.Fatal(err)
	}
	var uploaded struct {
		URL string `json:"url"`
	}
	if err := jjs.Unmarshal(body, &uploaded); err != nil || uploaded.URL == "" {
		t.Fatal("storage upload did not return an object URL")
	}
	issue(t, g, "user/SetAvatar", &userpb.SetAvatarRequest{
		SessionToken: user.SessionToken, AvatarUrl: uploaded.URL,
	}, &userpb.ProfileResponse{})
	profile := &userpb.ProfileResponse{}
	issue(t, g, "user/GetProfile", &userpb.GetProfileRequest{UserId: user.Profile.Id}, profile)
	if profile.GetProfile().GetAvatarUrl() != uploaded.URL {
		t.Fatal("public profile did not retain the stored avatar")
	}
	fetch, err := http.NewRequestWithContext(t.Context(), http.MethodGet, uploaded.URL, nil)
	if err != nil {
		t.Fatal("invalid avatar object URL")
	}
	object, err := g.http.Do(fetch)
	if err != nil {
		t.Fatal("could not read the avatar from storage")
	}
	defer object.Body.Close()
	got, err := io.ReadAll(object.Body)
	if err != nil {
		t.Fatal(err)
	}
	if object.StatusCode != http.StatusOK || !bytes.Equal(got, png) {
		t.Fatalf("avatar download returned HTTP %d or different bytes", object.StatusCode)
	}
}
