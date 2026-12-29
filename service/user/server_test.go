package user

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	database "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/session"
	mp "github.com/nyan233/airim/service/media/client/pb"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

const (
	testNow         = int64(1_700_000_000)
	testAccount     = "Alice_1"
	testPassword    = "password123"
	testInvitation  = "000000000000abcd"
	otherInvitation = "0000000000001234"
	testName        = "Alice"
	testSessionTTL  = time.Hour
)

type testSessions struct {
	next atomic.Uint64
}

func (s *testSessions) Set(_ context.Context, v *session.Session, ttl time.Duration) (string, error) {
	var identity pb.InspectSessionResponse
	if err := proto.Unmarshal(v.GetData(), &identity); err != nil || identity.UserId <= 0 || v.Type != "user" || v.Key != fmt.Sprint(identity.UserId) || v.RbacKey != "im:"+v.Key || ttl <= 0 {
		return "", errors.New("wrong session metadata")
	}
	return fmt.Sprintf("11111111-2222-4333-8444-%012d", s.next.Add(1)), nil
}

type fakeStore struct {
	users       map[string]*model.User
	byID        map[int64]*model.User
	sessions    map[string]*model.Session
	invitations map[string]*model.InvitationCode
	nextID      int64
}

func newFakeStore() *fakeStore {
	return &fakeStore{
		users:    make(map[string]*model.User),
		byID:     make(map[int64]*model.User),
		sessions: make(map[string]*model.Session),
		invitations: map[string]*model.InvitationCode{
			testInvitation:  {Code: testInvitation},
			otherInvitation: {Code: otherInvitation},
		},
	}
}

func copyUser(user *model.User) *model.User {
	cloned := *user
	return &cloned
}

func (s *fakeStore) InsertUserWithInvitation(_ context.Context, user *model.User, code string) (int64, error) {
	invitation := s.invitations[code]
	if err := availableInvitation(invitation); err != nil {
		return 0, err
	}
	if _, exists := s.users[user.Account]; exists {
		return 0, ErrConflict
	}
	s.nextID++
	cloned := copyUser(user)
	cloned.Id = s.nextID
	s.users[cloned.Account] = cloned
	s.byID[cloned.Id] = cloned
	invitation.UsedByUserId, invitation.UsedAt = cloned.Id, user.CreatedAt
	return cloned.Id, nil
}

func (s *fakeStore) UserByAccount(_ context.Context, account string) (*model.User, error) {
	user, ok := s.users[account]
	if !ok {
		return nil, fmt.Errorf("%w: user", ErrNotFound)
	}
	return copyUser(user), nil
}

func (s *fakeStore) UserByID(_ context.Context, id int64) (*model.User, error) {
	user, ok := s.byID[id]
	if !ok {
		return nil, fmt.Errorf("%w: user", ErrNotFound)
	}
	return copyUser(user), nil
}

func (s *fakeStore) UpdateUser(_ context.Context, id int64, set database.Set) error {
	user, ok := s.byID[id]
	if !ok {
		return fmt.Errorf("%w: user", ErrNotFound)
	}
	for column, value := range set {
		switch column {
		case "name":
			user.Name = value.(string)
		case "gender":
			user.Gender = value.(string)
		case "signature":
			user.Signature = value.(string)
		case "mood":
			user.Mood = value.(string)
		case "background_palette":
			user.BackgroundPalette = value.(string)
		case "background_pattern":
			user.BackgroundPattern = value.(string)
		case "background_file_id":
			user.BackgroundFileId = value.(string)
		case "background_url":
			user.BackgroundUrl = value.(string)
		case "background_updated_at":
			user.BackgroundUpdatedAt = value.(int64)
		case "avatar_file_id":
			user.AvatarFileId = value.(string)
		case "avatar_url":
			user.AvatarUrl = value.(string)
		case "updated_at":
			user.UpdatedAt = value.(int64)
		default:
			return fmt.Errorf("fake store cannot update column %q", column)
		}
	}
	return nil
}

func (s *fakeStore) InsertSession(_ context.Context, session *model.Session) error {
	if _, exists := s.sessions[session.TokenHash]; exists {
		return errors.New("duplicate session token")
	}
	cloned := *session
	s.sessions[cloned.TokenHash] = &cloned
	return nil
}

func (s *fakeStore) SessionByHash(_ context.Context, tokenHash string) (*model.Session, error) {
	session, ok := s.sessions[tokenHash]
	if !ok {
		return nil, fmt.Errorf("%w: session", ErrNotFound)
	}
	cloned := *session
	return &cloned, nil
}

func (s *fakeStore) DeleteSession(_ context.Context, tokenHash string) error {
	delete(s.sessions, tokenHash)
	return nil
}

func (s *fakeStore) DeleteExpiredSessions(_ context.Context, userID, before int64) error {
	for hash, session := range s.sessions {
		if session.UserId == userID && session.ExpiresAt < before {
			delete(s.sessions, hash)
		}
	}
	return nil
}

type fakeUploader struct {
	request  *mp.BeginUploadRequest
	response *mp.UploadResponse
	err      error
}

func (f *fakeUploader) PreUpload(_ context.Context, request *mp.BeginUploadRequest) (*mp.UploadResponse, error) {
	f.request = request
	if f.err != nil {
		return nil, f.err
	}
	return f.response, nil
}

func (f *fakeUploader) CheckAttachment(ctx context.Context, r *mp.CheckAttachmentRequest) (*mp.AssetResponse, error) {
	if r.UserId == 1 && r.ResourceId == "background-file" {
		return &mp.AssetResponse{Asset: &mp.Asset{ResourceId: r.ResourceId, Purpose: "profile_background", Ready: true, ThumbnailUrl: "https://objects.test/preview.jpg"}}, nil
	}
	if r.UserId != 1 || r.ResourceId != "avatar-file" {
		return nil, ErrInvalidArgument
	}
	return &mp.AssetResponse{Asset: &mp.Asset{ResourceId: r.ResourceId, Purpose: "avatar", Ready: true, ThumbnailUrl: "https://objects.test/airim-public/thumb/abcdef.file"}}, nil
}

func newTestServer(t *testing.T) (*Server, *fakeStore, *fakeUploader) {
	t.Helper()
	store := newFakeStore()
	uploader := &fakeUploader{response: &mp.UploadResponse{Asset: &mp.Asset{ResourceId: "avatar-file"}, Parts: []*mp.UploadPart{{UploadUrl: "https://objects.test/airim-im/im/file?partNumber=1&uploadId=task"}}, Encryption: &mp.Encryption{}, ExpiresAt: testNow + 900}}
	server := newServer(store, uploader, serverConfig{sessionTTL: testSessionTTL, maxAvatarBytes: 1 << 20})
	server.setSession = new(testSessions).Set
	server.revokeSession = func(context.Context, string) error { return nil }
	server.now = func() time.Time { return time.Unix(testNow, 0) }
	return server, store, uploader
}

func register(t *testing.T, server *Server) *pb.AuthResponse {
	t.Helper()
	response, err := server.Register(context.Background(), &pb.RegisterRequest{
		Account:        testAccount,
		Password:       testPassword,
		Name:           testName,
		InvitationCode: "  000000000000ABCD  ",
	})
	if err != nil {
		t.Fatalf("Register: %v", err)
	}
	return response
}

func TestRegisterCreatesUserAndSession(t *testing.T) {
	server, store, _ := newTestServer(t)
	response := register(t, server)

	if !session.ValidID(response.GetSessionToken()) {
		t.Fatalf("session token length = %d", len(response.GetSessionToken()))
	}
	if response.GetExpiresAt() != testNow+int64(testSessionTTL/time.Second) {
		t.Fatalf("expires_at = %d", response.GetExpiresAt())
	}
	profile := response.GetProfile()
	if profile.GetId() != 1 || profile.GetName() != testName || profile.GetGender() != "" {
		t.Fatalf("unexpected profile: %v", profile)
	}

	stored := store.byID[profile.GetId()]
	if stored == nil || stored.Account != "alice_1" {
		t.Fatalf("stored user = %+v", stored)
	}
	if stored.PasswordHash == testPassword || !verifyPassword(stored.PasswordHash, testPassword) {
		t.Fatalf("password was not hashed correctly")
	}
	session := store.sessions[hashSessionToken(response.GetSessionToken())]
	if session == nil || session.UserId != stored.Id || session.ExpiresAt != response.GetExpiresAt() {
		t.Fatalf("stored session = %+v", session)
	}
	if _, exists := store.sessions[response.GetSessionToken()]; exists {
		t.Fatal("raw session token must not be stored")
	}
}

func TestRegisterDefaultsNameToAccount(t *testing.T) {
	server, _, _ := newTestServer(t)
	response, err := server.Register(context.Background(), &pb.RegisterRequest{
		Account:        "bob_2",
		Password:       testPassword,
		InvitationCode: testInvitation,
	})
	if err != nil {
		t.Fatal(err)
	}
	if got := response.GetProfile().GetName(); got != "bob_2" {
		t.Fatalf("name = %q", got)
	}
}

func TestRegisterValidation(t *testing.T) {
	cases := []struct {
		name    string
		request *pb.RegisterRequest
	}{
		{"short account", &pb.RegisterRequest{Account: "ab", Password: testPassword}},
		{"bad account", &pb.RegisterRequest{Account: "has space", Password: testPassword}},
		{"non ascii account", &pb.RegisterRequest{Account: "名字", Password: testPassword}},
		{"short password", &pb.RegisterRequest{Account: testAccount, Password: "short"}},
		{"long password", &pb.RegisterRequest{Account: testAccount, Password: strings.Repeat("x", maxPasswordBytes+1)}},
		{"long name", &pb.RegisterRequest{Account: testAccount, Password: testPassword, Name: strings.Repeat("n", maxNameRunes+1)}},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			server, _, _ := newTestServer(t)
			if _, err := server.Register(context.Background(), tc.request); !errors.Is(err, ErrInvalidArgument) {
				t.Fatalf("error = %v, want ErrInvalidArgument", err)
			}
		})
	}
}

func TestRegisterDuplicateAccount(t *testing.T) {
	server, _, _ := newTestServer(t)
	register(t, server)
	_, err := server.Register(context.Background(), &pb.RegisterRequest{
		Account:        strings.ToUpper(testAccount),
		Password:       testPassword,
		InvitationCode: otherInvitation,
	})
	if !errors.Is(err, ErrConflict) {
		t.Fatalf("error = %v, want ErrConflict", err)
	}
}

func TestLoginAndLogout(t *testing.T) {
	server, store, _ := newTestServer(t)
	first := register(t, server)

	second, err := server.Login(context.Background(), &pb.LoginRequest{
		Account:  strings.ToUpper(testAccount),
		Password: testPassword,
	})
	if err != nil {
		t.Fatal(err)
	}
	if second.GetSessionToken() == first.GetSessionToken() {
		t.Fatal("login reused the existing session token")
	}
	if len(store.sessions) != 2 {
		t.Fatalf("session count = %d", len(store.sessions))
	}

	if _, err := server.Login(context.Background(), &pb.LoginRequest{Account: testAccount, Password: "wrong-password"}); !errors.Is(err, ErrUnauthenticated) {
		t.Fatalf("wrong password error = %v", err)
	}
	if _, err := server.Login(context.Background(), &pb.LoginRequest{Account: "nobody", Password: testPassword}); !errors.Is(err, ErrUnauthenticated) {
		t.Fatalf("unknown account error = %v", err)
	}

	if _, err := server.Logout(context.Background(), &pb.LogoutRequest{SessionToken: second.GetSessionToken()}); err != nil {
		t.Fatal(err)
	}
	if _, err := server.GetMyProfile(context.Background(), &pb.GetMyProfileRequest{SessionToken: second.GetSessionToken()}); !errors.Is(err, ErrUnauthenticated) {
		t.Fatalf("logged out session error = %v", err)
	}
	// Logging out again is idempotent.
	if _, err := server.Logout(context.Background(), &pb.LogoutRequest{SessionToken: second.GetSessionToken()}); err != nil {
		t.Fatalf("second logout: %v", err)
	}
}

func TestSessionExpires(t *testing.T) {
	server, _, _ := newTestServer(t)
	response := register(t, server)
	server.now = func() time.Time { return time.Unix(testNow, 0).Add(testSessionTTL + time.Second) }
	_, err := server.GetMyProfile(context.Background(), &pb.GetMyProfileRequest{SessionToken: response.GetSessionToken()})
	if !errors.Is(err, ErrUnauthenticated) {
		t.Fatalf("error = %v, want ErrUnauthenticated", err)
	}
}

func TestGetProfile(t *testing.T) {
	server, _, _ := newTestServer(t)
	register(t, server)
	response, err := server.GetProfile(context.Background(), &pb.GetProfileRequest{UserId: 1})
	if err != nil {
		t.Fatal(err)
	}
	if response.GetProfile().GetName() != testName {
		t.Fatalf("profile = %v", response.GetProfile())
	}
	if _, err := server.GetProfile(context.Background(), &pb.GetProfileRequest{UserId: 999}); !errors.Is(err, ErrNotFound) {
		t.Fatalf("missing user error = %v", err)
	}
	if _, err := server.GetProfile(context.Background(), &pb.GetProfileRequest{UserId: 0}); !errors.Is(err, ErrInvalidArgument) {
		t.Fatalf("invalid id error = %v", err)
	}
}

func TestUpdateProfilePartial(t *testing.T) {
	server, _, _ := newTestServer(t)
	auth := register(t, server)
	name := "Alice Cooper"
	gender := "female"
	signature := "hello"
	mood := "happy"
	response, err := server.UpdateProfile(context.Background(), &pb.UpdateProfileRequest{
		SessionToken: auth.GetSessionToken(),
		Name:         &name,
		Gender:       &gender,
		Signature:    &signature,
		Mood:         &mood,
	})
	if err != nil {
		t.Fatal(err)
	}
	profile := response.GetProfile()
	if profile.GetName() != name || profile.GetGender() != gender ||
		profile.GetSignature() != signature || profile.GetMood() != mood {
		t.Fatalf("profile = %v", profile)
	}

	// Only mood changes on the next call.
	server.now = func() time.Time { return time.Unix(testNow+10, 0) }
	newMood := "tired"
	response, err = server.UpdateProfile(context.Background(), &pb.UpdateProfileRequest{
		SessionToken: auth.GetSessionToken(),
		Mood:         &newMood,
	})
	if err != nil {
		t.Fatal(err)
	}
	profile = response.GetProfile()
	if profile.GetMood() != newMood || profile.GetName() != name || profile.GetSignature() != signature || profile.GetGender() != gender {
		t.Fatalf("partial update changed unrelated fields: %v", profile)
	}
	if profile.GetUpdatedAt() != testNow+10 {
		t.Fatalf("updated_at = %d", profile.GetUpdatedAt())
	}
}

func TestUpdateProfileValidation(t *testing.T) {
	server, _, _ := newTestServer(t)
	auth := register(t, server)
	emptyName := ""
	invalidGender := "unknown"
	longSignature := strings.Repeat("s", maxSignatureRunes+1)
	cases := []*pb.UpdateProfileRequest{
		{SessionToken: auth.GetSessionToken(), Name: &emptyName},
		{SessionToken: auth.GetSessionToken(), Gender: &invalidGender},
		{SessionToken: auth.GetSessionToken(), Signature: &longSignature},
	}
	for i, request := range cases {
		if _, err := server.UpdateProfile(context.Background(), request); !errors.Is(err, ErrInvalidArgument) {
			t.Fatalf("case %d error = %v, want ErrInvalidArgument", i, err)
		}
	}
}

func TestApplyAvatarUpload(t *testing.T) {
	server, _, uploader := newTestServer(t)
	auth := register(t, server)
	response, err := server.ApplyAvatarUpload(context.Background(), &pb.ApplyAvatarUploadRequest{
		SessionToken: auth.GetSessionToken(),
		Size:         1024,
		MediaType:    "image/png",
	})
	if err != nil {
		t.Fatal(err)
	}
	if response.GetUploadUrl() == "" || response.GetExpiresAt() != testNow+900 {
		t.Fatalf("response = %v", response)
	}
	if uploader.request == nil || uploader.request.GetPurpose() != "avatar" ||
		uploader.request.GetSize() != 1024 || uploader.request.GetMediaType() != "image/png" {
		t.Fatalf("upload request = %v", uploader.request)
	}

	cases := []*pb.ApplyAvatarUploadRequest{
		{SessionToken: "", Size: 1024, MediaType: "image/png"},
		{SessionToken: auth.GetSessionToken(), Size: 0, MediaType: "image/png"},
		{SessionToken: auth.GetSessionToken(), Size: 1024, MediaType: "text/plain"},
	}
	for i, request := range cases {
		if _, err := server.ApplyAvatarUpload(context.Background(), request); err == nil {
			t.Fatalf("case %d accepted", i)
		}
	}
}

func TestApplyAvatarUploadWithoutMedia(t *testing.T) {
	server, _, uploader := newTestServer(t)
	auth := register(t, server)
	server.uploader = nil
	_, err := server.ApplyAvatarUpload(context.Background(), &pb.ApplyAvatarUploadRequest{
		SessionToken: auth.GetSessionToken(),
		Size:         1024,
		MediaType:    "image/png",
	})
	if err == nil || uploader.request != nil {
		t.Fatalf("error = %v, uploader request = %v", err, uploader.request)
	}
}

func TestProfileBackground(t *testing.T) {
	server, _, _ := newTestServer(t)
	auth := register(t, server)
	change := func(bg *pb.ProfileBackground) (*pb.ProfileResponse, error) {
		return server.UpdateProfile(t.Context(), &pb.UpdateProfileRequest{SessionToken: auth.SessionToken, Background: bg})
	}
	for _, bg := range []*pb.ProfileBackground{{Palette: "other"}, {Palette: "mint", Pattern: "unknown"}, {Palette: "blue", FileId: "background-file"}, {PreviewUrl: "https://external.test/"}, {FileId: "avatar-file"}, {FileId: "foreign"}} {
		if _, e := change(bg); !errors.Is(e, ErrInvalidArgument) {
			t.Fatalf("accepted invalid background: %v", e)
		}
	}
	if r, e := change(&pb.ProfileBackground{Palette: "mint", Pattern: "stars"}); e != nil || r.Profile.GetBackground().GetPattern() != "stars" {
		t.Fatalf("preset: %v %v", r, e)
	}
	if _, e := change(&pb.ProfileBackground{FileId: "background-file"}); e != nil {
		t.Fatal(e)
	}
	signature := "only text"
	if _, e := server.UpdateProfile(t.Context(), &pb.UpdateProfileRequest{SessionToken: auth.SessionToken, Signature: &signature}); e != nil {
		t.Fatal(e)
	}
	r, e := server.GetProfile(t.Context(), &pb.GetProfileRequest{UserId: auth.Profile.Id})
	if e != nil || r.Profile.GetBackground().GetPreviewUrl() != "https://objects.test/preview.jpg" || r.Profile.BackgroundUpdatedAt == 0 || r.Profile.Signature != signature {
		t.Fatalf("public: %v %v", r, e)
	}
	if r, e := change(&pb.ProfileBackground{Palette: "default"}); e != nil || r.Profile.Background.GetFileId() != "" || r.Profile.Background.GetPreviewUrl() != "" || r.Profile.Background.GetPalette() != "default" {
		t.Fatalf("reset: %v %v", r, e)
	}
}

func TestSetAvatar(t *testing.T) {
	server, store, _ := newTestServer(t)
	auth := register(t, server)
	valid := "https://objects.test/airim-public/thumb/abcdef.file"
	response, err := server.SetAvatar(context.Background(), &pb.SetAvatarRequest{
		SessionToken: auth.GetSessionToken(),
		AvatarFileId: "avatar-file",
	})
	if err != nil {
		t.Fatal(err)
	}
	if response.GetProfile().GetAvatarUrl() != valid || store.byID[1].AvatarUrl != valid || store.byID[1].AvatarFileId != "avatar-file" {
		t.Fatalf("avatar not stored: %v", response.GetProfile())
	}

	invalid := []string{
		"https://evil.example/objects/abc",
		"https://objects.test/uploads/token",
		"https://objects.test/objects/",
		"https://objects.test/objects/abc?x=1",
		"not-a-url",
	}
	for _, raw := range invalid {
		if _, err := server.SetAvatar(context.Background(), &pb.SetAvatarRequest{
			SessionToken: auth.GetSessionToken(),
			AvatarUrl:    raw,
		}); !errors.Is(err, ErrInvalidArgument) {
			t.Fatalf("avatar %q error = %v, want ErrInvalidArgument", raw, err)
		}
	}

	response, err = server.SetAvatar(context.Background(), &pb.SetAvatarRequest{SessionToken: auth.GetSessionToken()})
	if err != nil {
		t.Fatal(err)
	}
	if response.GetProfile().GetAvatarUrl() != "" {
		t.Fatalf("avatar was not cleared: %v", response.GetProfile())
	}
}

func TestGatewayUserAndLogoutUseSignedIdentity(t *testing.T) {
	s, store, _ := newTestServer(t)
	login := register(t, s)
	digest := hashSessionToken(login.SessionToken)
	gateway := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "gateway"})
	ctx := rpc.WithIdentity(gateway, rpc.Identity{Type: "user", Key: fmt.Sprint(login.Profile.Id), RBACKey: "im:actor", SessionHash: digest})
	if _, err := s.GetMyProfile(gateway, &pb.GetMyProfileRequest{SessionToken: login.SessionToken}); !errors.Is(err, ErrUnauthenticated) {
		t.Fatalf("trusted bearer in gateway request body: %v", err)
	}
	profile, err := s.GetMyProfile(ctx, &pb.GetMyProfileRequest{})
	if err != nil || profile.Account != strings.ToLower(testAccount) || profile.GetProfile().GetId() != login.Profile.Id {
		t.Fatalf("header-only profile: %v", err)
	}
	failure := errors.New("unavailable")
	s.revokeSession = func(_ context.Context, hash string) error {
		if hash != digest || store.sessions[hash] == nil {
			t.Fatal("revocation must address the current durable session first")
		}
		return failure
	}
	if _, err := s.Logout(ctx, &pb.LogoutRequest{SessionToken: "ignored"}); !errors.Is(err, failure) || store.sessions[digest] == nil {
		t.Fatalf("lost revocation record after failed invalidation: %v", err)
	}
	s.revokeSession = func(_ context.Context, hash string) error {
		if hash != digest {
			t.Fatal("invalid session digest")
		}
		return nil
	}
	if _, err := s.Logout(ctx, &pb.LogoutRequest{}); err != nil || store.sessions[digest] != nil {
		t.Fatalf("header-only logout: %v", err)
	}
}
