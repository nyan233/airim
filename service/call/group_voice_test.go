package call

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/livekit/protocol/auth"
	lk "github.com/livekit/protocol/livekit"
	"github.com/nyan233/airim/service/call/client/pb"
	gp "github.com/nyan233/airim/service/group/client/pb"
	user "github.com/nyan233/airim/service/user/client"
)

func TestVoiceConfigIsOptIn(t *testing.T) {
	s, _ := fixture(t)
	t.Setenv("AIRIM_LIVEKIT_URL", "")
	if err := s.openVoice(); err != nil || s.voice != nil {
		t.Fatal("unexpected listener", err)
	}
	_, err := s.GetGroupVoice(caller, seat(""))
	assertCode(t, err, pb.ErrorCode_CALL_VOICE_DISABLED)
	t.Setenv("AIRIM_LIVEKIT_URL", "wss://rtc.example.test")
	t.Setenv("AIRIM_LIVEKIT_INTERNAL", "http://127.0.0.1:7880")
	t.Setenv("AIRIM_LIVEKIT_LISTEN", "127.0.0.1:0")
	file := filepath.Join(t.TempDir(), "keys")
	t.Setenv("AIRIM_LIVEKIT_KEY_FILE", file)
	key := voiceID()
	if err := os.WriteFile(file, []byte("{}"), 0600); err != nil {
		t.Fatal(err)
	}
	if s.openVoice() == nil {
		t.Fatal("unconfigured signing key")
	}
	if err := os.WriteFile(file, fmt.Appendf(nil, `{"%s":"%s"}`, key, voiceID()+voiceID()), 0600); err != nil {
		t.Fatal(err)
	}
	if err := s.openVoice(); err != nil {
		t.Fatal(err)
	}
	defer s.voice.listener.Close()
	if s.voice.key != key || s.voice.public != "wss://rtc.example.test" {
		t.Fatal("incorrect endpoint or key selected")
	}
}

const testGroup = "g_11111111111111111111111111111111"

type fakeVoice struct {
	lk.RoomService
	live     map[string]*lk.ParticipantInfo
	access   map[int64]*gp.AccessResponse
	capacity uint32
}

func (f *fakeVoice) CreateRoom(_ context.Context, r *lk.CreateRoomRequest) (*lk.Room, error) {
	f.capacity = r.MaxParticipants
	return &lk.Room{MaxParticipants: r.MaxParticipants}, nil
}
func (f *fakeVoice) ListParticipants(context.Context, *lk.ListParticipantsRequest) (*lk.ListParticipantsResponse, error) {
	l := new(lk.ListParticipantsResponse)
	for _, p := range f.live {
		l.Participants = append(l.Participants, p)
	}
	return l, nil
}
func (f *fakeVoice) RemoveParticipant(_ context.Context, r *lk.RoomParticipantIdentity) (*lk.RemoveParticipantResponse, error) {
	delete(f.live, r.Identity)
	return &lk.RemoveParticipantResponse{}, nil
}
func (f *fakeVoice) DeleteRoom(context.Context, *lk.DeleteRoomRequest) (*lk.DeleteRoomResponse, error) {
	clear(f.live)
	return &lk.DeleteRoomResponse{}, nil
}
func (f *fakeVoice) UpdateParticipant(_ context.Context, r *lk.UpdateParticipantRequest) (*lk.ParticipantInfo, error) {
	p := f.live[r.Identity]
	p.Permission = r.Permission
	return p, nil
}

func voiceFixture(t *testing.T) (*Server, *fakeVoice, func(int64)) {
	t.Helper()
	s, advance := fixture(t)
	f := &fakeVoice{live: map[string]*lk.ParticipantInfo{}, access: map[int64]*gp.AccessResponse{}}
	for uid := int64(1); uid <= 60; uid++ {
		f.access[uid] = &gp.AccessResponse{CanRead: true, CanSend: true, Role: gp.Role_ROLE_MEMBER, Self: &gp.Member{UserId: uid, JoinedRevision: 1}}
	}
	f.access[2].Role = gp.Role_ROLE_ADMIN
	secret := make([]byte, 32)
	rand.Read(secret)
	s.voice = &voiceService{api: f, key: voiceID(), secret: hex.EncodeToString(secret), access: func(_ context.Context, q *gp.AccessRequest) (*gp.AccessResponse, error) {
		return f.access[q.UserId], nil
	}}
	return s, f, advance
}
func seat(cid string) *pb.GroupVoiceRequest {
	return &pb.GroupVoiceRequest{GroupId: testGroup, CallId: cid, RequestId: voiceID()}
}
func beginVoice(t *testing.T, s *Server) (*pb.GroupVoiceResponse, *pb.GroupVoiceRequest) {
	t.Helper()
	q := seat("")
	r, err := s.StartGroupVoice(caller, q)
	if err != nil {
		t.Fatal(err)
	}
	q.CallId = r.Room.CallId
	return r, q
}
func TestVoiceAtomicCapacityAndBusy(t *testing.T) {
	s, f, _ := voiceFixture(t)
	start, q := beginVoice(t, s)
	if f.capacity != 50 || start.Capacity != 50 {
		t.Fatal("missing server or SFU limit")
	}
	retry := seat("")
	retry.RequestId = q.RequestId
	again, err := s.StartGroupVoice(caller, retry)
	if err != nil || again.Room.CallId != q.CallId {
		t.Fatal("non-idempotent start", err)
	}
	if sync, err := s.Sync(caller, &pb.SyncRequest{}); err != nil || sync.Update != nil {
		t.Fatal("group leaked into private calls")
	}
	_, err = s.Invite(caller, &pb.InviteRequest{PeerId: 2, RequestId: voiceID()})
	assertCode(t, err, pb.ErrorCode_CALL_BUSY)
	for i := int64(2); i <= 49; i++ {
		if _, err := s.JoinGroupVoice(as(i, "pc"), seat(q.CallId)); err != nil {
			t.Fatal(err)
		}
	}
	var wg sync.WaitGroup
	result := make(chan error, 10)
	for i := int64(50); i < 60; i++ {
		wg.Go(func() { _, err := s.JoinGroupVoice(as(i, "web"), seat(q.CallId)); result <- err })
	}
	wg.Wait()
	close(result)
	success := 0
	for err := range result {
		if err == nil {
			success++
		} else {
			assertCode(t, err, pb.ErrorCode_CALL_ROOM_FULL)
		}
	}
	view, err := s.GetGroupVoice(phone, seat(""))
	if success != 1 || err != nil || len(view.Room.Members) != 50 || !view.JoinedElsewhere || view.AccessToken != "" {
		t.Fatal("incorrect admission or leaked ticket", success, err)
	}
	_, err = s.JoinGroupVoice(phone, seat(q.CallId))
	assertCode(t, err, pb.ErrorCode_CALL_BUSY)
	if _, err = s.LeaveGroupVoice(caller, q); err != nil {
		t.Fatal(err)
	}
	if _, err = s.JoinGroupVoice(caller, q); err == nil {
		t.Fatal("stale join revived")
	}
	fresh := seat(q.CallId)
	if _, err = s.JoinGroupVoice(caller, fresh); err != nil {
		t.Fatal(err)
	}
	s.LeaveGroupVoice(caller, q)
	if _, err = s.SyncGroupVoice(caller, fresh); err != nil {
		t.Fatal("late leave evicted new lease", err)
	}
}

func TestVoiceAdmissionAndModeration(t *testing.T) {
	s, f, _ := voiceFixture(t)
	s.now = time.Now
	start, q := beginVoice(t, s)
	v, err := auth.ParseAPIToken(start.AccessToken)
	if err != nil {
		t.Fatal(err)
	}
	_, g, err := v.Verify(s.voice.secret)
	if err != nil || g.Video.GetCanPublish() || g.Video.GetCanPublishData() || !g.Video.GetCanSubscribe() || g.Video.RoomAdmin {
		t.Fatal("unsafe listener grants", err)
	}
	proxy := s.voiceHandler(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if strings.Contains(r.URL.RawQuery, "access_token") || r.Header.Get("Authorization") == "" {
			t.Error("un-normalized token")
		}
		w.WriteHeader(200)
	}), []string{"https://im.example"})
	check := func(origin string) int {
		r := httptest.NewRequest("GET", "/rtc/v1?access_token="+start.AccessToken, nil)
		r.Header.Set("Origin", origin)
		w := httptest.NewRecorder()
		proxy.ServeHTTP(w, r)
		return w.Code
	}
	if check("https://other.example") != 403 || check("https://im.example") != 200 {
		t.Fatal("origin guard")
	}
	native := httptest.NewRequest("GET", "/rtc", nil)
	native.Header.Set("Authorization", "Bearer "+start.AccessToken)
	w := httptest.NewRecorder()
	proxy.ServeHTTP(w, native)
	if w.Code != 200 {
		t.Fatal("native bearer was rejected")
	}
	native.URL.RawQuery = "access_token=other"
	w = httptest.NewRecorder()
	proxy.ServeHTTP(w, native)
	if w.Code != 401 {
		t.Fatal("ambiguous credential accepted")
	}
	b := seat(q.CallId)
	room, err := s.JoinGroupVoice(phone, b)
	if err != nil {
		t.Fatal(err)
	}
	for _, m := range room.Room.Members {
		f.live[m.Identity] = &lk.ParticipantInfo{Identity: m.Identity, State: lk.ParticipantInfo_ACTIVE}
	}
	if err = s.reconcileVoice(caller, testGroup); err != nil {
		t.Fatal(err)
	}
	q.Mic = true
	if _, err = s.SetGroupVoiceMic(caller, q); err != nil {
		t.Fatal(err)
	}
	p := f.live[g.Identity].Permission
	if !p.CanPublish || len(p.CanPublishSources) != 1 || p.CanPublishSources[0] != lk.TrackSource_MICROPHONE || p.CanPublishData {
		t.Fatal("unrestricted publisher")
	}
	f.access[1].CanSend = false
	if err = s.reconcileVoice(caller, testGroup); err != nil || f.live[g.Identity].Permission.CanPublish {
		t.Fatal("mute failed", err)
	}
	_, err = s.SetGroupVoiceMic(caller, q)
	assertCode(t, err, pb.ErrorCode_CALL_FORBIDDEN)
	_, err = s.EndGroupVoice(caller, q)
	assertCode(t, err, pb.ErrorCode_CALL_FORBIDDEN)
	f.access[1].CanRead = false
	if check("") != 401 {
		t.Fatal("stale grant reconnected")
	}
	if err = s.reconcileVoice(caller, testGroup); err != nil || len(f.live) != 1 {
		t.Fatal("removed member still present", err)
	}
	// The old WebSocket handshake completes after both cleanup passes.
	if err = s.reconcileVoice(caller, testGroup); err != nil {
		t.Fatal(err)
	}
	f.live[g.Identity] = &lk.ParticipantInfo{Identity: g.Identity, State: lk.ParticipantInfo_ACTIVE}
	if err = s.reconcileVoice(caller, testGroup); err != nil || len(f.live) != 1 || f.live[g.Identity] != nil {
		t.Fatal("late unauthorized participant survived", err)
	}
	if _, err = s.EndGroupVoice(phone, b); err != nil || len(f.live) != 0 {
		t.Fatal("admin failed", err)
	}
	last, err := s.GetGroupVoice(phone, b)
	if err != nil || last.Room != nil || last.LastCall.GetConnectedAtMs() == 0 || len(last.LastCall.Members) > 0 {
		t.Fatal("invalid duration")
	}
	f.access[2].Self.JoinedRevision++
	last, _ = s.GetGroupVoice(phone, b)
	if last.LastCall != nil {
		t.Fatal("revealed earlier call")
	}

}

func TestVoiceReminderClearsOnOtherDevices(t *testing.T) {
	for _, action := range []string{"dismiss", "join", "ended"} {
		t.Run(action, func(t *testing.T) {
			s, _, _ := voiceFixture(t)
			var events []string
			s.publish = func(_ context.Context, hints []user.Hint) []error {
				for _, h := range hints {
					n := h.Notification
					if h.UserID != 2 || h.OnlyDevice != "" || n.EventType != "call.group_voice" || string(n.Payload) != testGroup {
						t.Fatal("incorrect reminder scope")
					}
					events = append(events, n.EventId)
				}
				return nil
			}
			_, q := beginVoice(t, s)
			q.TargetId = 2
			if _, err := s.RemindGroupVoice(caller, q); err != nil {
				t.Fatal(err)
			}
			if view, err := s.GetGroupVoice(pc, q); err != nil || view.ReminderUntilMs == 0 {
				t.Fatal("missing on laptop", err)
			}
			var err error
			switch action {
			case "dismiss":
				_, err = s.DismissGroupVoice(phone, q)
			case "join":
				_, err = s.JoinGroupVoice(phone, seat(q.CallId))
			case "ended":
				_, err = s.LeaveGroupVoice(caller, q)
			}
			if err != nil || len(events) != 2 || events[0] == events[1] {
				t.Fatal("missing distinct refresh", err)
			}
			if view, err := s.GetGroupVoice(pc, q); err != nil || view.ReminderUntilMs != 0 {
				t.Fatal("stale reminder", err)
			}
		})
	}
}

func TestVoiceExpiryAndReminders(t *testing.T) {
	s, f, advance := voiceFixture(t)
	_, q := beginVoice(t, s)
	q.TargetId = 2
	if _, err := s.RemindGroupVoice(caller, q); err != nil {
		t.Fatal(err)
	}
	view, _ := s.GetGroupVoice(phone, q)
	if view.ReminderUntilMs == 0 {
		t.Fatal("missing reminder")
	}
	s.DismissGroupVoice(phone, q)
	s.RemindGroupVoice(caller, q)
	view, _ = s.GetGroupVoice(phone, q)
	if view.ReminderUntilMs != 0 {
		t.Fatal("duplicate reminder")
	}
	advance(21000)
	if err := s.reconcileVoice(caller, testGroup); err != nil {
		t.Fatal(err)
	}
	view, _ = s.GetGroupVoice(phone, q)
	if view.Room != nil || view.LastCall != nil {
		t.Fatal("unconnected join retained")
	}
	f.access[1].CanSend = false
	_, err := s.StartGroupVoice(caller, seat(""))
	assertCode(t, err, pb.ErrorCode_CALL_FORBIDDEN)
}
