//go:build integration

// Integration tests require the full local stack (metakv, nameserver,
// database, storage and user). Start it first and run with:
//
//	AIRIM_INTEGRATION=1 AIRIM_NAMESERVER_HOST=127.0.0.1 \
//	  go -C service/user test -tags integration -run TestUserService -v
package user_test

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"testing"
	"time"

	"github.com/nyan233/airim/service/user/client"
	"github.com/nyan233/airim/service/user/client/pb"
)

func integrationClient(t *testing.T) *client.Client {
	t.Helper()
	if os.Getenv("AIRIM_INTEGRATION") != "1" {
		t.Skip("set AIRIM_INTEGRATION=1 and start the local stack to run")
	}
	return client.NewClient("")
}

func TestUserServiceIntegration(t *testing.T) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	api := integrationClient(t)

	account := fmt.Sprintf("it_%d", time.Now().UnixNano()%1_000_000_000)
	const password = "password123"
	auth, err := api.Register(ctx, &pb.RegisterRequest{Account: account, Password: password, Name: "Integration"})
	if err != nil {
		t.Fatalf("Register: %v", err)
	}
	if auth.GetSessionToken() == "" || auth.GetProfile().GetId() == 0 {
		t.Fatalf("Register response = %v", auth)
	}

	login, err := api.Login(ctx, &pb.LoginRequest{Account: account, Password: password})
	if err != nil {
		t.Fatalf("Login: %v", err)
	}
	if login.GetSessionToken() == auth.GetSessionToken() {
		t.Fatal("Login reused the previous session token")
	}

	myProfile, err := api.GetMyProfile(ctx, &pb.GetMyProfileRequest{SessionToken: login.GetSessionToken()})
	if err != nil {
		t.Fatalf("GetMyProfile: %v", err)
	}
	if myProfile.GetAccount() != account {
		t.Fatalf("GetMyProfile account = %q", myProfile.GetAccount())
	}

	name := "Integration Updated"
	gender := "other"
	signature := "hello from integration"
	mood := "focused"
	updated, err := api.UpdateProfile(ctx, &pb.UpdateProfileRequest{
		SessionToken: login.GetSessionToken(),
		Name:         &name,
		Gender:       &gender,
		Signature:    &signature,
		Mood:         &mood,
	})
	if err != nil {
		t.Fatalf("UpdateProfile: %v", err)
	}
	if updated.GetProfile().GetName() != name || updated.GetProfile().GetGender() != gender ||
		updated.GetProfile().GetSignature() != signature || updated.GetProfile().GetMood() != mood {
		t.Fatalf("UpdateProfile response = %v", updated.GetProfile())
	}

	// Avatar flow: user service obtains a storage channel, the test uploads
	// bytes directly to storage, then attaches the returned resource URL.
	content := []byte("\x89PNG\r\n\x1a\nintegration-test")
	upload, err := api.ApplyAvatarUpload(ctx, &pb.ApplyAvatarUploadRequest{
		SessionToken: login.GetSessionToken(),
		Size:         int64(len(content)),
		MediaType:    "image/png",
	})
	if err != nil {
		t.Fatalf("ApplyAvatarUpload: %v", err)
	}
	request, err := http.NewRequestWithContext(ctx, http.MethodPost, upload.GetUploadUrl(), bytes.NewReader(content))
	if err != nil {
		t.Fatal(err)
	}
	request.Header.Set("Content-Type", "image/png")
	response, err := http.DefaultClient.Do(request)
	if err != nil {
		t.Fatalf("upload avatar: %v", err)
	}
	defer response.Body.Close()
	body, err := io.ReadAll(response.Body)
	if err != nil {
		t.Fatal(err)
	}
	if response.StatusCode != http.StatusOK && response.StatusCode != http.StatusCreated {
		t.Fatalf("upload status = %d, body = %s", response.StatusCode, body)
	}
	var uploaded struct {
		URL string `json:"url"`
	}
	if err := json.Unmarshal(body, &uploaded); err != nil || uploaded.URL == "" {
		t.Fatalf("upload response = %s, %v", body, err)
	}
	avatar, err := api.SetAvatar(ctx, &pb.SetAvatarRequest{
		SessionToken: login.GetSessionToken(),
		AvatarUrl:    uploaded.URL,
	})
	if err != nil {
		t.Fatalf("SetAvatar: %v", err)
	}
	if avatar.GetProfile().GetAvatarUrl() != uploaded.URL {
		t.Fatalf("avatar = %q, want %q", avatar.GetProfile().GetAvatarUrl(), uploaded.URL)
	}

	public, err := api.GetProfile(ctx, &pb.GetProfileRequest{UserId: auth.GetProfile().GetId()})
	if err != nil {
		t.Fatalf("GetProfile: %v", err)
	}
	if public.GetProfile().GetAvatarUrl() != uploaded.URL {
		t.Fatalf("public profile avatar = %q", public.GetProfile().GetAvatarUrl())
	}

	if _, err := api.Logout(ctx, &pb.LogoutRequest{SessionToken: login.GetSessionToken()}); err != nil {
		t.Fatalf("Logout: %v", err)
	}
	if _, err := api.GetMyProfile(ctx, &pb.GetMyProfileRequest{SessionToken: login.GetSessionToken()}); err == nil {
		t.Fatal("GetMyProfile succeeded after Logout")
	}
}
