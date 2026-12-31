package desktop

import (
	"context"
	"crypto/sha256"
	"errors"
	"fmt"
	callpb "github.com/nyan233/airim/client/pb/call"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"time"

	"github.com/nyan233/airim/client/internal/binding"
	"github.com/nyan233/airim/client/pb"
	user "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protoreflect"
	"google.golang.org/protobuf/types/known/anypb"
)

func hash(s string) string { return fmt.Sprintf("%x", sha256.Sum256([]byte(s))) }

var slotPattern = regexp.MustCompile("^[a-f0-9]{32}$")

func devicePath(a *pb.DesktopAttach) (string, error) {
	if !filepath.IsAbs(a.Support) || a.Gateway == "" || a.Slot != "" && !slotPattern.MatchString(a.Slot) {
		return "", errScope
	}
	if root := os.Getenv("AIRIM_SUPPORT_DIR"); root != "" && filepath.Clean(root) != filepath.Clean(a.Support) {
		return "", errScope
	}
	path := os.Getenv("AIRIM_STATE")
	if path == "" {
		path = filepath.Join(a.Support, "device-"+hash(a.Gateway)[:16]+".pb")
	}
	if a.Slot != "" {
		path += ".account-" + a.Slot + ".pb"
	}
	return path, nil
}
func (h *host) attach(p *connection, a *pb.DesktopAttach) (proto.Message, error) {
	h.attachMu.Lock()
	defer h.attachMu.Unlock()
	if h.ctx.Err() != nil || p.ctx.Err() != nil {
		return nil, errScope
	}
	path, err := devicePath(a)
	if err != nil {
		return nil, err
	}
	d := h.current.Load()
	if d != nil && d.path != path {
		h.mu.Lock()
		if h.call != nil {
			h.mu.Unlock()
			return nil, errors.New("end the active call before switching accounts")
		}
		h.mu.Unlock()
		h.current.Swap(nil).close()
		d = nil
	}
	if d == nil {
		s, err := OpenStore(path, a.Gateway)
		if errors.Is(err, ErrMigration) {
			return &pb.DesktopAttach{Migrate: true}, nil
		}
		if err != nil {
			return nil, err
		}
		opts, err := s.options()
		if err != nil {
			s.Close()
			return nil, err
		}
		opts.ProxyAddress = a.Proxy
		opts.DoHURL = a.Doh
		opts.TencentHTTPDNSToken = a.Httpdns
		client, err := binding.OpenResident(a.Gateway, opts)
		if err != nil {
			s.Close()
			return nil, err
		}
		ctx, cancel := context.WithCancel(h.ctx)
		d = &device{ctx: ctx, cancel: cancel, client: client, store: s, support: a.Support, path: path}
		d.calls = newCalls(h, d)
		d.alerts = newAlerts(h, d)
		h.current.Store(d)
		go d.pump(h)
		go d.calls.run()
	}
	return &pb.DesktopAttach{ImageOrigin: d.client.HTTPDNSImageOrigin(), MediaRoot: filepath.Join(d.support, "media-cache")}, nil
}
func (h *host) handle(ctx context.Context, p *connection, f *frame) (proto.Message, error) {
	if ctx.Err() != nil {
		return nil, ctx.Err()
	}
	if p.role == pb.DesktopHello_LAUNCHER {
		return nil, h.show(nil)
	}
	switch f.MethodId {
	case pb.DesktopMethod_WINDOW:
		w := new(pb.DesktopWindow)
		if err := proto.Unmarshal(f.Payload, w); err != nil {
			return nil, err
		}
		return h.window(p, w)
	case pb.DesktopMethod_ATTACH:
		a := new(pb.DesktopAttach)
		if err := proto.Unmarshal(f.Payload, a); err != nil {
			return nil, err
		}
		return h.attach(p, a)
	}
	d := h.current.Load()
	if d == nil || d.ctx.Err() != nil {
		return nil, errScope
	}
	switch f.MethodId {
	case pb.DesktopMethod_INVOKE:
		v := new(pb.InvokeRequest)
		if err := proto.Unmarshal(f.Payload, v); err != nil {
			return nil, err
		}
		if p.role == pb.DesktopHello_CALL_CONTROL {
			return d.calls.invoke(ctx, p, v)
		}
		return d.invoke(ctx, h, v)
	case pb.DesktopMethod_PAGE:
		v := new(pb.DesktopQuery)
		if err := proto.Unmarshal(f.Payload, v); err != nil {
			return nil, err
		}
		return d.store.page(v)
	case pb.DesktopMethod_CALL:
		v := new(pb.DesktopCall)
		if err := proto.Unmarshal(f.Payload, v); err != nil {
			return nil, err
		}
		return d.calls.command(ctx, p, v)
	case pb.DesktopMethod_PRIVATE_STORAGE:
		v := new(pb.DesktopPrivate)
		if err := proto.Unmarshal(f.Payload, v); err != nil {
			return nil, err
		}
		r, err := d.store.private(v)
		if err == nil && r.Updated {
			select {
			case d.alerts.opened <- struct{}{}:
			default:
			}
		}
		return r, err
	case pb.DesktopMethod_CACHE:
		v := new(pb.DesktopMedia)
		if err := proto.Unmarshal(f.Payload, v); err != nil {
			return nil, err
		}
		return d.media.request(d, p, v)
	}
	return nil, errScope
}

// publicRoutes validates each generated gateway method and the exact message
// type again. Restrict the UI further: no raw login/refresh, device delivery
// acknowledgements, subscription changes, call signals or full snapshots.
var uiRoutes = func() map[string]bool {
	r := map[string]bool{}
	for _, name := range strings.Fields(`
runtime/Metadata runtime/ApplyContact runtime/ContactProfile runtime/ContactQR runtime/ControlUpload runtime/Login runtime/Logout runtime/OpenPrivateChat runtime/ProxyAvatar runtime/PublicImage runtime/ReadBlocks runtime/RefreshContacts runtime/Register runtime/ScanContactFrame runtime/ScanContactQR runtime/Send runtime/SendOnce runtime/SetProxy runtime/Sync runtime/TestProxy runtime/UploadAvatar
bot/GetBot bot/GetInteractions bot/InstallBot bot/InvokeCallback bot/InvokeCommand bot/ListInstallations bot/ListMarket bot/PreviewInvitation bot/RemoveBot bot/UpdatePermissions
call/GetGroupVoice call/DismissGroupVoice call/RemindGroupVoice
contact/Respond contact/Update group/AddMember group/Create group/Get group/ListMembers group/ListMyGroups group/LookupMembers group/RemoveMember group/SearchMembers group/SetMember group/SetMyCard group/Update
key/List key/Publish local/BuildPublishRequest local/GenerateDeviceKeys local/GenerateMediaKey local/OpenText local/PreviewLink local/SealText local/TransformMediaChunk local/VerifyBundle
media/CompleteUpload media/DownloadChunk media/Get media/PreUpload media/UploadChunk
message/CancelStream message/GetReadState message/History message/MarkRead message/Revoke
user/GetChatDefaults user/GetConversationPreferences user/GetMyProfile user/GetProfile user/ListBlockedUsers user/RegisterPushEndpoint user/SearchProfiles user/SetChatDefaults user/SetConversationPreferences user/UnregisterPushEndpoint user/UpdateProfile
timeline/GetSettings timeline/SetSettings timeline/GetPeerPermission timeline/SetPeerPermission timeline/PublishPost timeline/RevokePost timeline/GetPost timeline/ListFeed timeline/ListUserPosts timeline/ListLikes timeline/ListComments timeline/SetLike timeline/AddComment timeline/ListNotifications timeline/MarkNotificationsRead timeline/CheckVisibility`) {
		r[name] = true
	}
	return r
}()

func (s *Store) identity() (int64, *user.AuthResponse, string) {
	// Calls must remain available while the SQLite writer is stalled.
	h := s.published.Load()
	return h.OwnerId, h.Session, h.GatewayEndpoint
}
func localToken(token string) string {
	if token == "" {
		return ""
	}
	return hash("desktop-session/" + token)
}
func credential(v protoreflect.Message, from, to string) error {
	if f := v.Descriptor().Fields().ByName("session_token"); f != nil {
		if supplied := v.Get(f).String(); supplied != "" && supplied != from {
			return errScope
		}
		v.Set(f, protoreflect.ValueOfString(to))
	}
	if f := v.Descriptor().Fields().ByName("resource"); f != nil && f.Message() != nil && v.Has(f) {
		return credential(v.Get(f).Message(), from, to)
	}
	return nil
}
func (d *device) invoke(ctx context.Context, h *host, q *pb.InvokeRequest) (proto.Message, error) {
	if !uiRoutes[q.Route] || q.Request == nil {
		return nil, errScope
	}
	if q.Route == "message/MarkRead" && (h.foreground.Load() < time.Now().UnixMilli() || d.calls.busy()) {
		return nil, errScope
	}
	if q.Route == "runtime/Logout" {
		d.calls.close()
		d.alerts.clear()
		d.media.close()
	}
	owner, auth, _ := d.store.identity()
	token := auth.GetSessionToken()
	input, err := q.Request.UnmarshalNew()
	if err != nil {
		return nil, err
	}
	if q.Route == "call/RemindGroupVoice" {
		req, ok := input.(*callpb.GroupVoiceRequest)
		if !ok || !d.calls.authorizeReminder(req) {
			return nil, errScope
		}
	}
	if err = credential(input.ProtoReflect(), localToken(token), token); err != nil {
		return nil, err
	}
	q.Request, err = anypb.New(input)
	if err != nil {
		return nil, err
	}
	resp, err := d.client.Invoke(ctx, q)
	if err != nil {
		return nil, err
	}
	d.names.observe(owner, auth.GetDeviceId(), resp)
	switch q.Route {
	case "user/SetConversationPreferences":
		go d.alerts.reconcile(true)
	case "runtime/Metadata":
		state := new(pb.RuntimeState)
		if err = resp.UnmarshalTo(state); err != nil {
			return nil, err
		}
		if a := state.Session; a != nil {
			state.Session = &user.AuthResponse{SessionToken: localToken(a.SessionToken), DeviceId: a.DeviceId, Profile: a.Profile, ContactIssuer: a.ContactIssuer, ExpiresAt: a.ExpiresAt}
		}
		resp, err = anypb.New(state)
	case "local/BuildPublishRequest":
		r, e := resp.UnmarshalNew()
		if e != nil {
			return nil, e
		}
		if e = credential(r.ProtoReflect(), token, localToken(token)); e != nil {
			return nil, e
		}
		resp, err = anypb.New(r)
	}
	return &pb.InvokeResponse{Result: &pb.InvokeResponse_Response{Response: resp}}, err
}

func (d *device) pump(h *host) {
	t := time.NewTicker(3 * time.Second)
	defer t.Stop()
	go d.alerts.run()
	for {
		select {
		case <-d.ctx.Done():
			return
		case <-t.C:
			if f := h.foreground.Load(); f != 0 && f < time.Now().UnixMilli() {
				h.background()
			}
		case e, ok := <-d.client.Runtime().Events():
			if !ok || h.current.Load() != d {
				return
			}
			if e.Kind == pb.EventKind_CONNECTED {
				d.calls.wake()
			}
			d.alerts.enqueue(e)
			if proto.Size(e) > controlLimit-128 {
				e = &pb.RuntimeEvent{Kind: pb.EventKind_STATE}
			}
			h.uiEvent(pb.DesktopMethod_RUNTIME_EVENT, e)
		}
	}
}
