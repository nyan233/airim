package call

import (
	"context"
	"errors"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
	"strings"
	"time"

	"github.com/livekit/protocol/auth"
	lk "github.com/livekit/protocol/livekit"
	"github.com/nyan233/airim/service/call/client/pb"
	group "github.com/nyan233/airim/service/group/client"
	gp "github.com/nyan233/airim/service/group/client/pb"
	jsoncodec "github.com/nyan233/jjs-go"
	"github.com/twitchtv/twirp"
)

const voiceCapacity = 50

type voiceService struct {
	api                 lk.RoomService
	key, secret, public string
	access              func(context.Context, *gp.AccessRequest) (*gp.AccessResponse, error)
	group               func(context.Context, *gp.GroupRequest) (*gp.GroupResponse, error)
	lookup              func(context.Context, *gp.LookupRequest) (*gp.MembersResponse, error)
	listener            *http.Server
}

func (s *Server) openVoice() error {
	raw := os.Getenv("AIRIM_LIVEKIT_URL")
	if raw == "" {
		return nil
	}
	public, err := url.Parse(raw)
	if err != nil || public.Scheme != "wss" || public.Host == "" || public.User != nil || public.RawQuery != "" || public.Path != "" || public.Fragment != "" {
		return errors.New("AIRIM_LIVEKIT_URL must be a wss origin")
	}
	origin, err := url.Parse(os.Getenv("AIRIM_LIVEKIT_INTERNAL"))
	if err != nil || (origin.Scheme != "http" && origin.Scheme != "https") || origin.Host == "" || origin.User != nil || origin.Path != "" || origin.RawQuery != "" {
		return errors.New("invalid AIRIM_LIVEKIT_INTERNAL")
	}
	data, err := os.ReadFile(os.Getenv("AIRIM_LIVEKIT_KEY_FILE"))
	if err != nil {
		return err
	}
	// Share a single JSON key map with LiveKit's YAML key_file reader. Reject
	// ambiguous rotation rather than relying on Go map iteration order.
	var keys map[string]string
	if jsoncodec.Unmarshal(data, &keys) != nil || len(keys) != 1 {
		return errors.New("expected one LiveKit key pair")
	}
	var key string
	for key = range keys {
		break
	}
	secret := keys[key]
	groups := group.NewClient(os.Getenv("AIRIM_GROUP_ADDR"))
	v := &voiceService{public: raw, key: key, secret: secret,
		api:    lk.NewRoomServiceProtobufClient(origin.String(), &http.Client{Timeout: 3 * time.Second}),
		access: groups.CheckAccess, group: groups.Get, lookup: groups.LookupMembers}
	if v.key == "" || len(v.secret) < 32 {
		return errors.New("configure a LiveKit key and secret of at least 32 bytes")
	}
	addr := os.Getenv("AIRIM_LIVEKIT_LISTEN")
	if addr == "" {
		addr = ":7980"
	}
	l, err := net.Listen("tcp", addr)
	if err != nil {
		return err
	}
	s.voice = v
	proxy := &httputil.ReverseProxy{Rewrite: func(p *httputil.ProxyRequest) { p.SetURL(origin) }}
	v.listener = &http.Server{ReadHeaderTimeout: 5 * time.Second, IdleTimeout: 30 * time.Second, MaxHeaderBytes: 32768,
		Handler: s.voiceHandler(proxy, strings.Split(os.Getenv("AIRIM_LIVEKIT_WEB_ORIGINS"), ","))}
	go v.listener.Serve(l)
	return nil
}

// This listener is the ONLY signal ingress. Never expose the RoomService,
// trust a client-supplied room name, or log a URL containing a browser JWT.
func (s *Server) voiceHandler(next http.Handler, origins []string) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		if r.Method != http.MethodGet || (r.URL.Path != "/rtc" && r.URL.Path != "/rtc/v1" && r.URL.Path != "/rtc/validate" && r.URL.Path != "/rtc/v1/validate") || r.URL.RawPath != "" {
			w.WriteHeader(http.StatusNotFound)
			return
		}
		if o := r.Header.Get("Origin"); o != "" {
			ok := false
			for _, allowed := range origins {
				if strings.TrimSpace(allowed) == o {
					ok = true
				}
			}
			if !ok {
				w.WriteHeader(http.StatusForbidden)
				return
			}
			w.Header().Set("Access-Control-Allow-Origin", o)
			w.Header().Add("Vary", "Origin")
		}
		// Normalize both transports to one unambiguous upstream credential.
		q, err := url.ParseQuery(r.URL.RawQuery)
		token := q.Get("access_token")
		if h := r.Header.Get("Authorization"); h != "" {
			if !strings.HasPrefix(h, "Bearer ") || token != "" {
				w.WriteHeader(http.StatusUnauthorized)
				return
			}
			token = strings.TrimPrefix(h, "Bearer ")
		}
		ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
		ok := err == nil && len(q["access_token"]) <= 1 && s.authorizeVoice(ctx, token)
		cancel()
		if !ok {
			w.WriteHeader(http.StatusUnauthorized)
			return
		}
		q.Del("access_token")
		r.URL.RawQuery = q.Encode()
		r.Header.Del("Cookie")
		r.Header.Del("IM_SESSION_ID")
		r.Header.Set("Authorization", "Bearer "+token)
		next.ServeHTTP(w, r)
	})
}

func (s *Server) authorizeVoice(ctx context.Context, token string) bool {
	v := s.voice
	verifier, err := auth.ParseAPIToken(token)
	if err != nil || verifier.APIKey() != v.key {
		return false
	}
	claims, g, err := verifier.Verify(v.secret)
	if err != nil || claims.ExpiresAt == nil || !s.now().Before(claims.ExpiresAt.Time) || g.Video == nil || !g.Video.RoomJoin {
		return false
	}
	groupID, cid, ok := strings.Cut(g.Video.Room, ".")
	if !ok || !voiceGroup.MatchString(groupID) || !callID.MatchString(cid) {
		return false
	}
	st, _, err := s.readVoice(ctx, groupID)
	if err != nil || st.GetRoom().GetCallId() != cid || st.Room.EndedAtMs != 0 {
		return false
	}
	for _, m := range st.Room.Members {
		if m.Identity != g.Identity {
			continue
		}
		seat := st.Seats[m.UserId]
		if seat == nil || seat.ExpiresAtMs <= s.now().UnixMilli() {
			return false
		}
		a, err := v.check(ctx, groupID, m.UserId)
		return err == nil && a.Self.GetJoinedRevision() == seat.JoinedRevision &&
			(!g.Video.GetCanPublish() || (m.Mic && a.CanSend))
	}
	return false
}

func (v *voiceService) check(ctx context.Context, groupID string, uid int64) (*gp.AccessResponse, error) {
	a, err := v.access(ctx, &gp.AccessRequest{GroupId: groupID, UserId: uid})
	if err != nil {
		return nil, err
	}
	if !a.GetCanRead() || a.Self == nil || a.Self.IsBot {
		return nil, forbidden()
	}
	return a, nil
}

func roomName(r *pb.GroupVoice) string { return r.GroupId + "." + r.CallId }

func (v *voiceService) ticket(m *pb.VoiceMember, r *pb.GroupVoice) (string, error) {
	grant := &auth.VideoGrant{RoomJoin: true, Room: roomName(r)}
	grant.SetCanPublish(false)
	grant.SetCanPublishData(false)
	grant.SetCanSubscribe(true)
	grant.SetCanUpdateOwnMetadata(false)
	return auth.NewAccessToken(v.key, v.secret).SetIdentity(m.Identity).SetName(m.Name).SetValidFor(45 * time.Second).SetVideoGrant(grant).ToJWT()
}

func (v *voiceService) admin(ctx context.Context, r *pb.GroupVoice, create bool) (context.Context, error) {
	grant := &auth.VideoGrant{Room: roomName(r), RoomAdmin: !create, RoomCreate: create}
	t, err := auth.NewAccessToken(v.key, v.secret).SetValidFor(time.Minute).SetVideoGrant(grant).ToJWT()
	if err != nil {
		return nil, err
	}
	return twirp.WithHTTPRequestHeaders(ctx, http.Header{"Authorization": {"Bearer " + t}})
}

func (v *voiceService) create(ctx context.Context, r *pb.GroupVoice) error {
	ctx, err := v.admin(ctx, r, true)
	if err != nil {
		return err
	}
	actual, err := v.api.CreateRoom(ctx, &lk.CreateRoomRequest{Name: roomName(r), MaxParticipants: voiceCapacity, EmptyTimeout: 60, DepartureTimeout: 60})
	if err == nil && actual.GetMaxParticipants() != voiceCapacity {
		return errors.New("unexpected LiveKit capacity")
	}
	return err
}
func (v *voiceService) mic(ctx context.Context, r *pb.GroupVoice, id string, on bool) error {
	ctx, err := v.admin(ctx, r, false)
	if err != nil {
		return err
	}
	p := &lk.ParticipantPermission{CanSubscribe: true, CanPublish: on}
	if on {
		p.CanPublishSources = []lk.TrackSource{lk.TrackSource_MICROPHONE}
	}
	_, err = v.api.UpdateParticipant(ctx, &lk.UpdateParticipantRequest{Room: roomName(r), Identity: id, Permission: p})
	return err
}
func absent(err error) bool {
	var t twirp.Error
	return errors.As(err, &t) && t.Code() == twirp.NotFound
}
func (v *voiceService) remove(ctx context.Context, r *pb.GroupVoice, id string) error {
	ctx, err := v.admin(ctx, r, id == "")
	if err != nil {
		return err
	}
	if id == "" {
		_, err = v.api.DeleteRoom(ctx, &lk.DeleteRoomRequest{Room: roomName(r)})
	} else {
		_, err = v.api.RemoveParticipant(ctx, &lk.RoomParticipantIdentity{Room: roomName(r), Identity: id, RevokeTokenTs: time.Now().Unix() + 5})
	}
	if absent(err) {
		return nil
	}
	return err
}
