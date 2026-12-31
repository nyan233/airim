package core

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"net/http"
	"slices"
	"strings"
	"sync"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	contactpb "github.com/nyan233/airim/client/pb/contact"
	messagepb "github.com/nyan233/airim/client/pb/message"
	timelinepb "github.com/nyan233/airim/client/pb/timeline"
	userpb "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protoreflect"
	"google.golang.org/protobuf/types/known/anypb"
)

var (
	ErrClosed       = errors.New("client runtime is closed")
	ErrNoSession    = errors.New("sign in to continue")
	ErrStateGateway = errors.New("client state belongs to a different gateway or has no gateway binding")
)

type rpcInvoker interface {
	Invoke(context.Context, proto.Message, string) (proto.Message, error)
}

// Runtime owns a single local device, one active session, and its message cache.
type Runtime struct {
	transfers    fileTransfers
	gateway      rpcInvoker
	endpoint     string
	objectOrigin string
	network      networkRoute
	onState      func(*clientpb.StateChange) (bool, error)
	pages        *pageState

	timelineRefresh    sync.Mutex
	timelineFeed       *timelinepb.FeedResponse
	timelineReady      bool
	timelineGeneration uint64
	timelineWake       chan struct{}
	op                 sync.Mutex
	sending            map[sendID]*sendFlight // guarded by op
	mu                 sync.Mutex
	state              *clientpb.RuntimeState
	readCheck          time.Time // guarded by mu, shared by host and MQTT timers
	calls              chan *clientpb.RuntimeEvent
	events             chan *clientpb.RuntimeEvent
	wake               chan struct{}
	ctx                context.Context
	cancel             context.CancelFunc
	interrupt          context.CancelFunc
	started            bool
	active             bool
	background         bool // Keep MQTT without foreground-only work.
	worker             sync.WaitGroup
	closeOnce          sync.Once
}

func NewRuntime(gateway *Gateway, options *RuntimeOptions) (*Runtime, error) {
	if gateway == nil || gateway.canonicalURL == "" {
		return nil, errors.New("client runtime requires a gateway")
	}
	query, err := options.dnsQuery()
	if err != nil {
		return nil, err
	}
	// A gateway can be shared by hosts. Only this session follows its proxy.
	local := *gateway
	r, err := newRuntime(&local, options, gateway.canonicalURL)
	if err != nil {
		return nil, err
	}
	r.network.base = gateway.http.Transport
	r.network.dns = r.newHTTPDNS(query)
	local.http = &http.Client{
		Transport:     &r.network,
		Timeout:       gateway.http.Timeout,
		CheckRedirect: gateway.http.CheckRedirect,
		Jar:           gateway.http.Jar,
	}
	if options != nil && options.ProxyAddress != "" {
		if err := r.SetProxy(options.ProxyAddress); err != nil {
			r.Close()
			return nil, err
		}
	}
	return r, nil
}

func newRuntime(gateway rpcInvoker, options *RuntimeOptions, endpoint string) (*Runtime, error) {
	if options == nil {
		options = &RuntimeOptions{}
	}
	state := &clientpb.RuntimeState{GatewayEndpoint: endpoint}
	if p := options.Paged; p != nil && (p.Epoch <= 0 || p.Revision < 0 || p.Exchange == nil || options.OnState != nil || options.StoreState != nil) {
		return nil, errors.New("invalid paged storage configuration")
	}
	if options.Initial != nil {
		if options.Initial.GatewayEndpoint != endpoint {
			return nil, ErrStateGateway
		}
		state = proto.CloneOf(options.Initial)
		for _, chat := range state.Conversations {
			if options.Paged == nil {
				restoreMessages(chat)
			} else if len(chat.Messages) != 0 || len(chat.Blocks) != 0 {
				return nil, errors.New("paged bootstrap contains history")
			}
		}
		// Only revalidated data can be shown after resuming a session.
		state.Greetings = nil
		if state.Timeline != nil {
			state.Timeline.Feed = nil
		}
	}
	ctx, cancel := context.WithCancel(context.Background())
	r := &Runtime{objectOrigin: strings.TrimSuffix(options.ObjectOrigin, "/"), calls: make(chan *clientpb.RuntimeEvent, 64), timelineWake: make(chan struct{}, 1), gateway: gateway, endpoint: endpoint, state: state, events: make(chan *clientpb.RuntimeEvent, 64), wake: make(chan struct{}, 1), ctx: ctx, cancel: cancel, active: true}
	r.onState = options.StoreState
	if callback := options.OnState; r.onState == nil && callback != nil {
		r.onState = func(c *clientpb.StateChange) (bool, error) { return false, callback(c) }
	}
	if options.Paged != nil {
		r.pages = &pageState{PagedStore: *options.Paged}
		r.pages.indexChats(state)
	}
	var err error
	if state.DeviceInstanceId == "" {
		state.DeviceInstanceId, err = newID()
		if err == nil {
			err = r.commit(state)
		}
		if err != nil {
			cancel()
			return nil, err
		}
	}
	return r, nil
}

func newID() (string, error) {
	var id [16]byte
	_, err := rand.Read(id[:])
	return hex.EncodeToString(id[:]), err
}

func (r *Runtime) Start(ctx context.Context) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.started || r.ctx.Err() != nil {
		return
	}
	r.started = true
	r.worker.Add(1)
	go func() {
		defer r.worker.Done()
		runCtx, cancel := context.WithCancel(ctx)
		defer cancel()
		stop := context.AfterFunc(r.ctx, cancel)
		defer stop()
		r.run(runCtx)
	}()
}

func (r *Runtime) SetActive(active bool) {
	mode := clientpb.RealtimeMode_SUSPENDED
	if active {
		mode = clientpb.RealtimeMode_FOREGROUND
	}
	r.SetRealtimeMode(mode)
}

// SetRealtimeMode changes both flags under one lock. A foreground/background
// transition must never tear down a live subscription.
func (r *Runtime) SetRealtimeMode(mode clientpb.RealtimeMode) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.ctx.Err() != nil {
		return
	}
	wasConnected := r.active || r.background
	foreground := mode == clientpb.RealtimeMode_FOREGROUND
	wasActive := r.active
	r.active, r.background = foreground, mode == clientpb.RealtimeMode_BACKGROUND
	if wasActive != foreground {
		r.invalidateTimelineLocked()
	}
	if wasConnected != (r.active || r.background) {
		r.signalLocked()
	} else if foreground && !wasActive {
		select {
		case r.timelineWake <- struct{}{}:
		default:
		}
	}
}

func (r *Runtime) signalLocked() {
	if r.interrupt != nil {
		r.interrupt()
	}
	select {
	case r.wake <- struct{}{}:
	default:
	}
}

func (r *Runtime) Close() error {
	r.closeOnce.Do(func() {
		r.mu.Lock()
		r.cancel()
		r.mu.Unlock()
		r.worker.Wait()
		r.op.Lock()
		defer r.op.Unlock()
		r.network.replace(nil)
		if d := r.network.dns; d != nil {
			d.client.CloseIdleConnections()
			d.direct.CloseIdleConnections()
		}
		close(r.events)
		close(r.calls)
	})
	return nil
}

func (r *Runtime) Events() <-chan *clientpb.RuntimeEvent { return r.events }

func (r *Runtime) Snapshot() *clientpb.RuntimeState {
	return r.snapshot(proto.CloneOf[*clientpb.RuntimeState])
}

// SnapshotAny encodes the same projection as Snapshot without duplicating
// every message. Only the serialized bytes may escape to the host.
func (r *Runtime) SnapshotAny() (*anypb.Any, error) {
	return anypb.New(r.snapshot(snapshotForEncoding))
}

// MetadataAny retains the snapshot's session and visibility filters. The
// native UI obtains only changed conversation headers from its SQLite host.
func (r *Runtime) MetadataAny() (*anypb.Any, error) {
	if !r.Paged() {
		return nil, errors.New("metadata requires paged storage")
	}
	view := r.snapshot(snapshotForEncoding)
	view.Conversations = nil
	return anypb.New(view)
}

// commitEvent publishes a new immutable state. Copy the top-level fields
// (including unknowns), then detach only what the visibility filters edit.
// In particular, slices.DeleteFunc writes through the slice backing array.
func snapshotForEncoding(published *clientpb.RuntimeState) *clientpb.RuntimeState {
	view := shallowState(published)
	view.Applications = slices.Clone(published.Applications)
	view.DismissedGreetings = slices.Clone(published.DismissedGreetings)
	view.Timeline = proto.CloneOf(published.Timeline)
	return view
}

// Never copy a generated protobuf's internal synchronization fields.
func shallowState(published *clientpb.RuntimeState) *clientpb.RuntimeState {
	view := new(clientpb.RuntimeState)
	src, dst := published.ProtoReflect(), view.ProtoReflect()
	src.Range(func(field protoreflect.FieldDescriptor, value protoreflect.Value) bool {
		dst.Set(field, value)
		return true
	})
	dst.SetUnknown(src.GetUnknown())
	return view
}

func (r *Runtime) snapshot(copyState func(*clientpb.RuntimeState) *clientpb.RuntimeState) *clientpb.RuntimeState {
	r.mu.Lock()
	state := copyState(r.state)
	r.timelineSnapshotLocked(state)
	r.mu.Unlock()
	state.DismissedGreetings = slices.DeleteFunc(state.DismissedGreetings, func(d *clientpb.GreetingDismissal) bool { return d.OwnerId != state.OwnerId || state.Session == nil })
	now := time.Now().UnixMilli()
	state.Applications = slices.DeleteFunc(state.Applications, func(c *contactpb.Contact) bool { return c.ExpiresAtMs <= now })
	if state.GetSession().GetSessionToken() == "" {
		state.OwnerId = 0
		state.Conversations = nil
		state.PendingSends = nil
		state.PendingApplications = nil
		state.ContactEventIds = nil
		state.Greetings = nil
		state.Contacts = nil
		state.Applications = nil
	}
	return state
}

func (r *Runtime) cloneState() *clientpb.RuntimeState {
	r.mu.Lock()
	defer r.mu.Unlock()
	return proto.Clone(r.state).(*clientpb.RuntimeState)
}

func (r *Runtime) emit(event *clientpb.RuntimeEvent) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.emitLocked(event)
}

func (r *Runtime) emitForSession(token string, event *clientpb.RuntimeEvent) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if token == r.state.GetSession().GetSessionToken() {
		r.emitLocked(event)
	}
}

func (r *Runtime) emitLocked(event *clientpb.RuntimeEvent) {
	if r.ctx.Err() != nil {
		return
	}
	select {
	case r.events <- event:
	default:
		// Events are change notifications. Consumers can always read the current snapshot.
		select {
		case <-r.events:
		default:
		}
		select {
		case r.events <- event:
		default:
		}
	}
}

func (r *Runtime) commit(state *clientpb.RuntimeState) error {
	return r.commitEvent(state, &clientpb.RuntimeEvent{Kind: clientpb.EventKind_STATE})
}

func (r *Runtime) commitEvent(state *clientpb.RuntimeState, event *clientpb.RuntimeEvent) error {
	state.Greetings = slices.DeleteFunc(state.Greetings, func(g *clientpb.Greeting) bool {
		return greetingDone(state, g.PeerId, g.ApplicationVersion, g.AcceptedAtMs)
	})
	taken, err := r.persist(state, event)
	if err != nil {
		return err
	}
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.state.GetSession().GetSessionToken() != state.GetSession().GetSessionToken() {
		r.readCheck = time.Time{}
		for _, task := range r.transfers.uploads {
			task.cancel()
		}
		r.transfers = fileTransfers{}
		r.clearEventsLocked()
		r.timelineGeneration++
		r.timelineReady = false
		r.timelineFeed = nil
		r.signalLocked()
	}
	r.publishLocked(state)
	if taken {
		// Keep metadata for receipts/revocation. Never strip pending requests,
		// RPC responses or events, which can share the original entry.
		for _, chat := range r.state.Conversations {
			for _, e := range chat.Messages {
				if sealed := e.GetContent().GetEncrypted(); e.MsgId > 0 && sealed != nil {
					sealed.Envelopes = nil
				}
			}
		}
	}
	r.emitLocked(event)
	return nil
}

func (r *Runtime) operation(ctx context.Context, fn func(context.Context, *clientpb.RuntimeState) error) error {
	return r.withPublishedState(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		return fn(ctx, proto.CloneOf(state))
	})
}

// withPublishedState keeps the operation lock, session checks and cancellation
// of operation. The published state is immutable. Clone before making changes.
func (r *Runtime) withPublishedState(ctx context.Context, fn func(context.Context, *clientpb.RuntimeState) error) error {
	r.op.Lock()
	defer r.op.Unlock()
	if r.Paged() {
		defer func() { r.pages.revoked = nil; r.pages.edit = nil }()
	}
	if r.ctx.Err() != nil {
		return ErrClosed
	}
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	stop := context.AfterFunc(r.ctx, cancel)
	defer stop()
	if err := ctx.Err(); err != nil {
		return err
	}
	r.mu.Lock()
	state := r.state
	r.mu.Unlock()
	return fn(ctx, state)
}

func invoke[T proto.Message](ctx context.Context, r *Runtime, route string, request proto.Message) (T, error) {
	var zero T
	response, err := r.gateway.Invoke(ctx, request, route)
	if err != nil {
		return zero, err
	}
	typed, ok := response.(T)
	if !ok {
		return zero, fmt.Errorf("%s returned %T, expected %T", route, response, zero)
	}
	return typed, nil
}

func (r *Runtime) Login(ctx context.Context, account, password string) error {
	_, err := r.authenticate(ctx, "user/Login", func(device string) proto.Message {
		return &userpb.LoginRequest{Account: account, Password: password, DeviceInstanceId: device}
	})
	return err
}

func (r *Runtime) Register(ctx context.Context, account, password, name, invitationCode string) error {
	_, err := r.authenticate(ctx, "user/Register", func(device string) proto.Message {
		return &userpb.RegisterRequest{
			Account: account, Password: password, Name: name,
			DeviceInstanceId: device, InvitationCode: invitationCode,
		}
	})
	return err
}

func (r *Runtime) authenticate(ctx context.Context, route string, request func(string) proto.Message) (*userpb.AuthResponse, error) {
	var response *userpb.AuthResponse
	err := r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		auth, err := invoke[*userpb.AuthResponse](ctx, r, route, request(state.DeviceInstanceId))
		if err != nil {
			return err
		}
		if auth.GetSessionToken() == "" || auth.GetProfile().GetId() <= 0 || auth.GetDeviceId() == "" || auth.GetDeviceKey() == "" || auth.GetMqttTopic() == "" || auth.GetMqttUrl() == "" {
			return fmt.Errorf("%s returned incomplete device credentials", route)
		}
		if state.OwnerId == auth.Profile.Id && state.GetSession().GetDeviceId() != auth.DeviceId {
			for _, conversation := range state.Conversations {
				conversation.ConfirmedCursor = 0
			}
		}
		state.Greetings = nil
		if state.OwnerId != auth.Profile.Id {
			state.Timeline = nil
			state.Conversations = nil
			state.PendingSends = nil
			state.PendingApplications = nil
			state.ContactEventIds = nil
			state.Contacts = nil
			state.Applications = nil
		}
		state.OwnerId, state.Session = auth.Profile.Id, auth
		if err := r.commit(state); err != nil {
			return err
		}
		response = auth
		return nil
	})
	return response, err
}

func (r *Runtime) Logout(ctx context.Context) error {
	_, err := r.logout(ctx, "")
	return err
}

func (r *Runtime) logout(ctx context.Context, expectedToken string) (*userpb.LogoutResponse, error) {
	response := &userpb.LogoutResponse{}
	err := r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token := state.GetSession().GetSessionToken()
		if expectedToken != "" && expectedToken != token {
			return ErrNoSession
		}
		if token == "" {
			return nil
		}
		state.Session = nil
		state.Greetings = nil
		state.Contacts = nil
		state.Applications = nil
		if err := r.commit(state); err != nil {
			return err
		}
		var err error
		response, err = invoke[*userpb.LogoutResponse](ctx, r, "user/Logout", &userpb.LogoutRequest{SessionToken: token})
		return err
	})
	return response, err
}

// RefreshSession rotates the active token while retaining its device credentials.
func (r *Runtime) RefreshSession(ctx context.Context) (*userpb.AuthResponse, error) {
	return r.refreshSession(ctx, "")
}

func (r *Runtime) refreshSession(ctx context.Context, expectedToken string) (*userpb.AuthResponse, error) {
	var response *userpb.AuthResponse
	err := r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		token, err := sessionToken(state)
		if err != nil {
			return err
		}
		if expectedToken != "" && expectedToken != token {
			return ErrNoSession
		}
		auth, err := invoke[*userpb.AuthResponse](ctx, r, "user/RefreshSession", &userpb.RefreshSessionRequest{SessionToken: token})
		if err != nil {
			return err
		}
		session := state.Session
		if auth.GetSessionToken() == "" || auth.GetExpiresAt() <= time.Now().Unix() ||
			auth.GetProfile().GetId() != state.OwnerId || auth.GetDeviceId() != session.GetDeviceId() {
			return errors.New("user/RefreshSession returned inconsistent session identity")
		}
		session.SessionToken, session.ExpiresAt, session.Profile = auth.SessionToken, auth.ExpiresAt, auth.Profile
		if auth.GetContactIssuer() != "" {
			session.ContactIssuer = auth.ContactIssuer
		}
		if auth.GetMqttUrl() != "" {
			session.MqttUrl = auth.MqttUrl
		}
		if err := r.commit(state); err != nil {
			return err
		}
		response = session
		return nil
	})
	return response, err
}

func sessionToken(state *clientpb.RuntimeState) (string, error) {
	session := state.GetSession()
	if session.GetSessionToken() == "" || session.GetExpiresAt() <= time.Now().Unix() {
		return "", ErrNoSession
	}
	return session.SessionToken, nil
}

// Invoke calls a gateway operation using the active token when the request's
// session_token field is empty.
func (r *Runtime) Invoke(ctx context.Context, request proto.Message, route string) (proto.Message, error) {
	switch route {
	case "media/PreUpload", "media/UploadChunk", "media/CompleteUpload":
		return r.invokeUpload(ctx, request, route)
	}
	if strings.HasPrefix(route, "call/") {
		return r.invokeCall(ctx, request, route)
	}
	// Older native bindings still pass a PeerRequest. Upgrade at the client boundary.
	if legacy, ok := request.(*contactpb.PeerRequest); ok && route == "contact/Apply" {
		state := r.Snapshot()
		if legacy.GetSessionToken() != "" && legacy.SessionToken != state.GetSession().GetSessionToken() {
			return nil, ErrNoSession
		}
		c, err := r.ApplyContact(ctx, state.OwnerId, legacy.GetPeerId())
		if err != nil {
			return nil, err
		}
		return &contactpb.ContactResponse{Contact: c}, nil
	}
	switch route {
	case "user/Login":
		if typed, ok := request.(*userpb.LoginRequest); ok && typed != nil {
			return r.authenticate(ctx, route, func(device string) proto.Message {
				return &userpb.LoginRequest{Account: typed.Account, Password: typed.Password, DeviceInstanceId: device}
			})
		}
	case "user/Register":
		if typed, ok := request.(*userpb.RegisterRequest); ok && typed != nil {
			return r.authenticate(ctx, route, func(device string) proto.Message {
				input := proto.CloneOf(typed)
				input.DeviceInstanceId = device
				return input
			})
		}
	case "user/Logout":
		if typed, ok := request.(*userpb.LogoutRequest); ok && typed != nil {
			return r.logout(ctx, typed.GetSessionToken())
		}
	case "user/RefreshSession":
		if typed, ok := request.(*userpb.RefreshSessionRequest); ok && typed != nil {
			return r.refreshSession(ctx, typed.GetSessionToken())
		}
	case "message/Revoke":
		if typed, ok := request.(*messagepb.MessageRequest); ok && typed != nil {
			entry, err := r.RevokeMessage(ctx, typed)
			if err != nil {
				return nil, err
			}
			return &messagepb.MessageResponse{Message: entry}, nil
		}
	case "message/Send":
		if typed, ok := request.(*messagepb.SendRequest); ok && typed != nil {
			entry, err := r.SendMessage(ctx, typed)
			if err != nil {
				return nil, err
			}
			return &messagepb.MessageResponse{Message: entry}, nil
		}
	}
	var response proto.Message
	err := r.withPublishedState(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		if request != nil && request.ProtoReflect().IsValid() {
			fields := request.ProtoReflect().Descriptor().Fields()
			tokenField := fields.ByName("session_token")
			// A queued request from an old account must not override the runtime session.
			scoped := strings.HasPrefix(route, "media/") || strings.HasPrefix(route, "timeline/") || strings.HasPrefix(route, "bot/") || route == "message/ListBlocks" || route == "message/CancelStream" || route == "message/History" || route == "message/MarkRead" || route == "message/GetReadState"
			if scoped && tokenField != nil {
				supplied := request.ProtoReflect().Get(tokenField).String()
				if supplied != "" && supplied != state.GetSession().GetSessionToken() {
					return ErrNoSession
				}
			}
			if tokenField != nil && tokenField.Kind() == protoreflect.StringKind && request.ProtoReflect().Get(tokenField).String() == "" {
				token, err := sessionToken(state)
				if err != nil {
					return err
				}
				request = proto.Clone(request)
				request.ProtoReflect().Set(tokenField, protoreflect.ValueOfString(token))
			}
		}
		var err error
		response, err = r.invokeTransfer(ctx, request, route, state.OwnerId)
		if err != nil {
			return err
		}
		if r.Paged() && route == "message/History" {
			return r.saveHistory(state, request.(*messagepb.HistoryRequest), response.(*messagepb.PageResponse))
		}
		if r.Paged() {
			switch route {
			case "message/MarkRead", "message/GetReadState":
				target := request.(interface {
					GetPeerId() int64
					GetGroupId() string
				})
				key := conversationKey{target.GetPeerId(), target.GetGroupId()}
				return r.applyRead(r.editChats(state, key), key, response.(*messagepb.ReadResponse))
			case "user/SetChatDefaults":
				if request.(*userpb.SetChatDefaultsRequest).ShareReadReceipts != nil {
					r.mu.Lock()
					r.readCheck = time.Time{}
					r.mu.Unlock()
				}
			}
		}
		var profile *userpb.Profile
		switch route {
		case "timeline/SetSettings", "timeline/SetPeerPermission", "timeline/PublishPost", "timeline/RevokePost", "timeline/MarkNotificationsRead", "timeline/AddComment", "timeline/SetLike", "contact/Remove", "contact/Respond", "user/SetConversationPreferences":
			r.invalidateTimeline(state.GetSession().GetSessionToken())
			select {
			case r.timelineWake <- struct{}{}:
			default:
			}
		}
		switch route {
		case "user/UpdateProfile", "user/SetAvatar":
			if result, ok := response.(*userpb.ProfileResponse); ok {
				profile = result.GetProfile()
			}
		case "user/GetMyProfile":
			if result, ok := response.(*userpb.MyProfileResponse); ok {
				profile = result.GetProfile()
			}
		}
		if profile != nil && state.Session != nil && profile.Id == state.OwnerId {
			next := proto.CloneOf(state)
			next.Session.Profile = proto.CloneOf(profile)
			return r.commit(next)
		}
		return nil
	})
	return response, err
}

func (r *Runtime) clearEventsLocked() {
	for {
		select {
		case <-r.calls:
			continue
		default:
		}
		select {
		case <-r.events:
		default:
			return
		}
	}
}
