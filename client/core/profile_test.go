package core

import (
	"context"
	clientpb "github.com/nyan233/airim/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
	"path/filepath"
	"testing"
)

func TestOwnProfileUpdatesPersistWithoutReplacingSession(t *testing.T) {
	for _, route := range []string{"user/GetMyProfile", "user/UpdateProfile", "user/SetAvatar"} {
		t.Run(route, func(t *testing.T) {
			store := NewFileStore(filepath.Join(t.TempDir(), "state.pb"))
			profile := &userpb.Profile{Id: 100, Name: "updated", Signature: "new signature"}
			r := testRuntime(t, store, func(_ context.Context, _ proto.Message, _ string) (proto.Message, error) {
				if route == "user/GetMyProfile" {
					return &userpb.MyProfileResponse{Profile: profile}, nil
				}
				return &userpb.ProfileResponse{Profile: profile}, nil
			})
			initial := r.Snapshot()
			initial.Session = testSession()
			initial.OwnerId = 100
			if err := r.commit(initial); err != nil {
				t.Fatal(err)
			}
			var request proto.Message = &userpb.UpdateProfileRequest{}
			if route == "user/GetMyProfile" {
				request = &userpb.GetMyProfileRequest{}
			}
			if route == "user/SetAvatar" {
				request = &userpb.SetAvatarRequest{}
			}
			if _, err := r.Invoke(t.Context(), request, route); err != nil {
				t.Fatal(err)
			}
			raw, err := store.Load()
			if err != nil {
				t.Fatal(err)
			}
			saved := &clientpb.RuntimeState{}
			if err := proto.Unmarshal(raw, saved); err != nil {
				t.Fatal(err)
			}
			if saved.GetSession().GetProfile().GetName() != "updated" || saved.GetSession().GetSessionToken() != "session" {
				t.Fatal("profile or session not preserved")
			}
			profile.Id = 999
			if _, err := r.Invoke(t.Context(), request, route); err != nil {
				t.Fatal(err)
			}
			if r.Snapshot().GetSession().GetProfile().GetId() != 100 {
				t.Fatal("another user's profile replaced current identity")
			}
		})
	}
}
