package user

import (
	"strings"
	"testing"

	"github.com/nyan233/airim/service/user/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

// TestGatewayJSONContract pins the JSON shapes used by gateway's
// POST /api/user/<Method> endpoints. The gateway forwards the request body
// verbatim and the service decodes it with the jjs-go codec, so enum-like
// values are plain strings and optional fields stay optional.
func TestGatewayJSONContract(t *testing.T) {
	t.Run("chat defaults and overrides distinguish false from omitted", func(t *testing.T) {
		var defaults pb.SetChatDefaultsRequest
		if err := jjs.Unmarshal([]byte(`{"e2ee":false}`), &defaults); err != nil || defaults.E2Ee == nil || *defaults.E2Ee || defaults.ShareReadReceipts != nil {
			t.Fatalf("defaults: %v, %v", &defaults, err)
		}
		var chat pb.SetConversationPreferencesRequest
		if err := jjs.Unmarshal([]byte(`{"peer_id":8,"share_read_receipts":false,"inherit_e2ee":true}`), &chat); err != nil ||
			chat.ShareReadReceipts == nil || *chat.ShareReadReceipts || chat.E2Ee != nil || !chat.InheritE2Ee {
			t.Fatalf("chat: %v, %v", &chat, err)
		}
	})

	t.Run("register", func(t *testing.T) {
		var request pb.RegisterRequest
		if err := jjs.Unmarshal([]byte(`{"account":"alice_1","password":"password123","name":"Alice"}`), &request); err != nil {
			t.Fatal(err)
		}
		if request.GetAccount() != "alice_1" || request.GetPassword() != "password123" || request.GetName() != "Alice" {
			t.Fatalf("request = %v", &request)
		}
	})

	t.Run("update profile", func(t *testing.T) {
		var request pb.UpdateProfileRequest
		body := `{"session_token":"token","name":"Alice","gender":"female","signature":"hi","mood":"happy"}`
		if err := jjs.Unmarshal([]byte(body), &request); err != nil {
			t.Fatal(err)
		}
		if request.GetSessionToken() != "token" {
			t.Fatalf("session token = %q", request.GetSessionToken())
		}
		if request.Name == nil || *request.Name != "Alice" ||
			request.Gender == nil || *request.Gender != "female" ||
			request.Signature == nil || *request.Signature != "hi" ||
			request.Mood == nil || *request.Mood != "happy" {
			t.Fatalf("optional fields = %+v", &request)
		}

		var partial pb.UpdateProfileRequest
		if err := jjs.Unmarshal([]byte(`{"session_token":"token","mood":"ok"}`), &partial); err != nil {
			t.Fatal(err)
		}
		if partial.Name != nil || partial.Gender != nil || partial.Signature != nil || partial.Mood == nil || *partial.Mood != "ok" {
			t.Fatalf("partial request = %+v", &partial)
		}
	})

	t.Run("avatar requests", func(t *testing.T) {
		var apply pb.ApplyAvatarUploadRequest
		if err := jjs.Unmarshal([]byte(`{"session_token":"token","size":1024,"media_type":"image/png"}`), &apply); err != nil {
			t.Fatal(err)
		}
		if apply.GetSize() != 1024 || apply.GetMediaType() != "image/png" {
			t.Fatalf("apply request = %v", &apply)
		}
		var set pb.SetAvatarRequest
		if err := jjs.Unmarshal([]byte(`{"session_token":"token","avatar_url":"http://storage/objects/id"}`), &set); err != nil {
			t.Fatal(err)
		}
		if set.GetAvatarUrl() != "http://storage/objects/id" {
			t.Fatalf("set avatar request = %v", &set)
		}
	})

	t.Run("auth response", func(t *testing.T) {
		response := &pb.AuthResponse{
			SessionToken: "token",
			ExpiresAt:    123,
			Profile:      &pb.Profile{Id: 1, Name: "Alice", Gender: "female", Signature: "hi", Mood: "happy"},
		}
		data, err := jjs.Marshal(response)
		if err != nil {
			t.Fatal(err)
		}
		encoded := string(data)
		for _, want := range []string{`"session_token":"token"`, `"expires_at":123`, `"gender":"female"`, `"id":1`} {
			if !strings.Contains(encoded, want) {
				t.Fatalf("response JSON %s lacks %s", encoded, want)
			}
		}
	})
}
