package core

import (
	"context"
	"errors"
	"fmt"
	"net"
	"net/url"
	"time"

	"github.com/coder/websocket"
	mqtt "github.com/eclipse/paho.mqtt.golang"
	"github.com/nyan233/airim/client/internal/connectauth"
	clientpb "github.com/nyan233/airim/client/pb"
	grouppb "github.com/nyan233/airim/client/pb/group"
	messagepb "github.com/nyan233/airim/client/pb/message"
	mqttpb "github.com/nyan233/airim/client/pb/mqtt"
	userpb "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
)

const (
	reconnectMin   = time.Second
	reconnectMax   = 30 * time.Second
	reconcileEvery = time.Minute
)

func (r *Runtime) emitError(err error) {
	r.emitErrorForSession("", err)
}

func (r *Runtime) emitErrorForSession(token string, err error) {
	// Background requests (including timeline catch-up) can lose the network
	// independently of MQTT. Don't turn validation or server errors into
	// transient connection warnings.
	var transport net.Error
	if errors.As(err, &transport) {
		r.emitRouteError(token, "runtime/HTTP", err)
		return
	}
	r.emitRouteError(token, "", err)
}

func (r *Runtime) emitRouteError(token, route string, err error) {
	if errors.Is(err, context.Canceled) || errors.Is(err, ErrClosed) {
		return
	}
	event := &clientpb.RuntimeEvent{Kind: clientpb.EventKind_ERROR, Error: ErrorStatus(err), Detail: err.Error(), FailedRoute: route}
	if token == "" {
		r.emit(event)
	} else {
		r.emitForSession(token, event)
	}
}

func (r *Runtime) run(ctx context.Context) {
	backoff := reconnectMin
	for ctx.Err() == nil {
		r.mu.Lock()
		select {
		case <-r.wake:
		default:
		}
		auth := r.state.GetSession()
		active := r.active || r.background
		connectionCtx, cancel := context.WithCancel(ctx)
		r.interrupt = cancel
		r.mu.Unlock()

		if !active || auth.GetSessionToken() == "" || auth.GetExpiresAt() <= time.Now().Unix() {
			cancel()
			select {
			case <-ctx.Done():
			case <-r.wake:
				backoff = reconnectMin
			}
			continue
		}
		deadline := time.Unix(auth.ExpiresAt, 0)
		attempt, end := context.WithDeadline(connectionCtx, deadline)
		connected, err := r.serveRealtime(attempt, auth)
		if err != nil && connectionCtx.Err() == nil {
			if errors.Is(attempt.Err(), context.DeadlineExceeded) {
				r.emitErrorForSession(auth.GetSessionToken(), ErrNoSession)
			} else {
				// Only a successful subscription supersedes this error. HTTP
				// polling can still work while the broker is unreachable.
				r.emitRouteError(auth.GetSessionToken(), "runtime/Connect", err)
			}
		}
		end()
		cancel()
		if connected {
			backoff = reconnectMin
		}
		timer := time.NewTimer(backoff)
		select {
		case <-ctx.Done():
		case <-r.wake:
			backoff = reconnectMin
		case <-timer.C:
			backoff = min(2*backoff, reconnectMax)
		}
		timer.Stop()
	}
}

func awaitMQTT(ctx context.Context, token mqtt.Token) error {
	select {
	case <-ctx.Done():
		return ctx.Err()
	case <-token.Done():
		return token.Error()
	}
}

func (r *Runtime) serveRealtime(ctx context.Context, auth *userpb.AuthResponse) (bool, error) {
	notifications := make(chan *mqttpb.Notification, 128)
	overflow := make(chan struct{}, 1)
	lost := make(chan error, 1)
	client, err := newMQTTClient(ctx, auth, lost, &r.network)
	if err == nil {
		defer client.Disconnect(0)
		connectCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
		err = awaitMQTT(connectCtx, client.Connect())
		if err == nil {
			err = awaitMQTT(connectCtx, client.Subscribe(auth.GetMqttTopic(), 1, func(_ mqtt.Client, msg mqtt.Message) {
				n := new(mqttpb.Notification)
				if err := proto.Unmarshal(msg.Payload(), n); err != nil {
					r.emitErrorForSession(auth.GetSessionToken(), err)
					return
				}
				if r.routeCall(auth.GetSessionToken(), n) {
					return
				}
				select {
				case notifications <- n:
				default:
					select {
					case overflow <- struct{}{}:
					default:
					}
				}
			}))
		}
		cancel()
	}
	if ctx.Err() != nil {
		return false, ctx.Err()
	}
	if err != nil {
		// Poll HTTP while MQTT is unavailable so devices can catch up between reconnect attempts.
		r.reconcileSession(ctx, auth.GetSessionToken(), false)
		return false, err
	}
	r.emitForSession(auth.GetSessionToken(), &clientpb.RuntimeEvent{Kind: clientpb.EventKind_CONNECTED})
	defer r.emitForSession(auth.GetSessionToken(), &clientpb.RuntimeEvent{Kind: clientpb.EventKind_DISCONNECTED})
	defer r.invalidateTimeline(auth.GetSessionToken())
	var retry <-chan time.Time
	delay := reconnectMin
	bind := func() {
		retry = nil
		_, err := invoke[*grouppb.BindSubscriptionsResponse](ctx, r, "group/BindSubscriptions", &grouppb.BindSubscriptionsRequest{SessionToken: auth.SessionToken})
		if err != nil {
			retry = time.After(delay)
			delay = min(reconnectMax, delay*2)
		}
		// Catch up on the initial attempt, and again when a delayed bind succeeds.
		if err == nil || delay == 2*reconnectMin {
			r.catchUp(ctx, auth.SessionToken)
		}
	}
	bind()
	ticker := time.NewTicker(reconcileEvery)
	defer ticker.Stop()
	expiry := time.NewTimer(time.Hour)
	defer expiry.Stop()
	for {
		wait := time.Hour
		r.mu.Lock()
		for _, c := range r.state.Applications {
			if remaining := time.Until(time.UnixMilli(c.ExpiresAtMs)); remaining > 0 {
				wait = min(wait, remaining)
			}
		}
		if d := timelineDeadline(r.timelineFeed, r.state.GetTimeline().GetCheckedAtMs()); d > 0 {
			wait = min(wait, max(time.Millisecond, time.Until(time.UnixMilli(d))))
		}
		r.mu.Unlock()
		expiry.Reset(wait)
		select {
		case <-ctx.Done():
			return true, ctx.Err()
		case err := <-lost:
			return true, err
		case <-r.timelineWake:
			if err := r.refreshTimeline(ctx, auth.SessionToken, "", false); err != nil {
				r.emitErrorForSession(auth.SessionToken, err)
			}
		case <-expiry.C:
			if err := r.refreshTimeline(ctx, auth.SessionToken, "", true); err != nil {
				r.emitErrorForSession(auth.SessionToken, err)
			}
			if err := r.refreshContacts(ctx, auth.SessionToken, nil); err != nil {
				r.emitRouteError(auth.SessionToken, "runtime/RefreshContacts", err)
			}
		case <-retry:
			bind()
		case <-ticker.C:
			r.reconcileSession(ctx, auth.GetSessionToken(), false)
		case <-overflow:
			r.catchUp(ctx, auth.GetSessionToken())
		case payload := <-notifications:
			event, err := r.handleDecoded(ctx, auth.GetSessionToken(), payload)
			if err != nil {
				r.emitErrorForSession(auth.GetSessionToken(), err)
			}
			if event != nil && err == nil && ctx.Err() == nil {
				r.emitForSession(auth.GetSessionToken(), event)
			}
		}
	}
}

func (r *Runtime) catchUp(ctx context.Context, token string) {
	r.reconcileSession(ctx, token, true)
}

func (r *Runtime) reconcileSession(ctx context.Context, token string, forceReads bool) {
	ctx, cancel := context.WithTimeout(ctx, 45*time.Second)
	defer cancel()
	r.invalidateTimeline(token)
	if err := r.syncWithReads(ctx, token, forceReads); err != nil {
		r.emitRouteError(token, "runtime/Sync", err)
	}
	if err := r.refreshContacts(ctx, token, nil); err != nil {
		r.emitRouteError(token, "runtime/RefreshContacts", err)
	}
	if err := r.refreshTimeline(ctx, token, "", false); err != nil {
		r.emitErrorForSession(token, err)
	}
}

func newMQTTClient(ctx context.Context, auth *userpb.AuthResponse, lost chan<- error, route *networkRoute) (mqtt.Client, error) {
	broker, err := url.Parse(auth.GetMqttUrl())
	if err != nil || broker.Host == "" || (broker.Scheme != "ws" && broker.Scheme != "wss") {
		return nil, errors.New("invalid MQTT WebSocket URL")
	}
	if route.dns != nil && broker.Scheme == "wss" {
		route.dns.setBroker(broker.Hostname())
	}
	password, err := connectauth.NewConnectPassword(auth.GetDeviceId(), auth.GetDeviceKey(), time.Now())
	if err != nil {
		return nil, err
	}
	options := mqtt.NewClientOptions().AddBroker(broker.String()).
		SetClientID(auth.GetDeviceId()).SetUsername(auth.GetDeviceId()).SetPassword(password).
		SetCleanSession(true).SetProtocolVersion(4).SetAutoReconnect(false).SetOrderMatters(true).
		SetConnectTimeout(8 * time.Second).SetKeepAlive(20 * time.Second).
		SetConnectionLostHandler(func(_ mqtt.Client, err error) {
			select {
			case lost <- err:
			default:
			}
		}).
		SetCustomOpenConnectionFn(func(uri *url.URL, options mqtt.ClientOptions) (net.Conn, error) {
			dialCtx, cancel := context.WithTimeout(ctx, options.ConnectTimeout)
			defer cancel()
			conn, _, err := websocket.Dial(dialCtx, uri.String(), mqttDialOptions(route))
			if err != nil {
				return nil, err
			}
			return websocket.NetConn(ctx, conn, websocket.MessageBinary), nil
		})
	return mqtt.NewClient(options), nil
}

func (r *Runtime) handleNotification(ctx context.Context, token string, payload []byte) (*clientpb.RuntimeEvent, error) {
	notification := &mqttpb.Notification{}
	if err := proto.Unmarshal(payload, notification); err != nil {
		return nil, fmt.Errorf("decode MQTT notification: %w", err)
	}
	return r.handleDecoded(ctx, token, notification)
}
func (r *Runtime) handleDecoded(ctx context.Context, token string, notification *mqttpb.Notification) (*clientpb.RuntimeEvent, error) {
	event := &clientpb.RuntimeEvent{Kind: clientpb.EventKind_NOTIFICATION, EventId: notification.GetEventId(), Notification: notification}
	if notification.GetSchemaVersion() != 1 {
		return event, nil
	}
	switch notification.GetEventType() {
	case "group.membership.changed":
		return event, r.syncWithReads(ctx, token, false)
	case "timeline.liked", "timeline.commented", "timeline.notifications.changed", "timeline.feed.changed", "timeline.invalidated", "timeline.settings.changed":
		return nil, r.refreshTimeline(ctx, token, notification.EventId, notification.EventType == "timeline.invalidated" || notification.EventType == "timeline.settings.changed")
	case "contact.accepted", "contact.changed":
		r.mu.Lock()
		running := r.started
		r.mu.Unlock()
		if running {
			r.invalidateTimeline(token)
			select {
			case r.timelineWake <- struct{}{}:
			default:
			}
		}
		err := r.refreshContacts(ctx, token, notification)
		if errors.Is(err, errDuplicateContactEvent) {
			return nil, nil
		}
		if err != nil {
			return nil, err
		}
		return event, nil
	case "message.block.written":
		event.Kind = clientpb.EventKind_MESSAGE_BLOCK_WRITTEN
	case "message.new":
		event.Kind = clientpb.EventKind_MESSAGE_NEW
	case "message.revoked":
		event.Kind = clientpb.EventKind_MESSAGE_REVOKED
	case "message.read":
		event.Kind = clientpb.EventKind_MESSAGE_READ
	case "message.peer_read":
		event.Kind = clientpb.EventKind_MESSAGE_PEER_READ
	default:
		return event, nil
	}
	hint := &messagepb.NotificationHint{}
	if err := proto.Unmarshal(notification.GetPayload(), hint); err != nil {
		return event, fmt.Errorf("decode MQTT message hint: %w", err)
	}
	if event.Kind == clientpb.EventKind_MESSAGE_NEW && len(hint.Updates) > 0 {
		return r.handleConversationUpdates(ctx, token, event, hint.Updates)
	}
	key := conversationKey{peer: hint.GetPeerId(), group: hint.GetGroupId()}
	if !key.valid() {
		return event, errors.New("MQTT message hint has an invalid conversation")
	}
	event.PeerId, event.GroupId, event.MessageId = key.peer, key.group, hint.GetMsgId()
	var notice *clientpb.RuntimeEvent
	err := r.chatOperation(ctx, key, func(ctx context.Context, state *clientpb.RuntimeState) error {
		if state.GetSession().GetSessionToken() != token {
			return context.Canceled
		}
		switch event.Kind {
		case clientpb.EventKind_MESSAGE_NEW, clientpb.EventKind_MESSAGE_REVOKED, clientpb.EventKind_MESSAGE_BLOCK_WRITTEN:
			chat := conversationFor(state, key)
			before := chat.Cursor
			if event.Kind == clientpb.EventKind_MESSAGE_NEW && applyPushedEntries(state, chat, event.MessageId, hint.Entries) {
				if err := r.commit(state); err != nil {
					return err
				}
			}
			if chat.Cursor < event.MessageId || event.MessageId <= 0 {
				if err := r.syncConversation(ctx, state, token, key); err != nil {
					return err
				}
			}
			entry, err := r.lookup(state, chat, event.MessageId)
			if err != nil || entry == nil {
				return err
			}
			if event.Kind == clientpb.EventKind_MESSAGE_REVOKED {
				if err := r.checkRevocations(ctx, state, token, key, []*messagepb.Entry{entry}); err != nil {
					return err
				}
			}
			if entry.Kind == messagepb.Kind_KIND_MULTI_BLOCK && entry.RevokedAtMs == 0 {
				cached := MessageBlocks(chat, entry.MsgId)
				if (event.Kind == clientpb.EventKind_MESSAGE_NEW && len(cached) > 0) || (event.Kind == clientpb.EventKind_MESSAGE_BLOCK_WRITTEN && int64(len(cached)) > hint.GetBlockId()) {
					return nil
				}
				if err := r.syncBlocks(ctx, state, token, chat, entry); err != nil {
					return err
				}
				event.Blocks = MessageBlocks(chat, entry.MsgId)
			}
			event.Message = entry
			if event.Kind == clientpb.EventKind_MESSAGE_NEW {
				notice, err = r.notice(state, chat, event, before)
				if err != nil {
					return err
				}
			}
		default:
			return r.pullRead(ctx, state, token, key)
		}
		return nil
	})
	if err == nil && notice != nil {
		r.emitForSession(token, notice)
	}
	return event, err
}

// Only real-time MQTT processing calls this, never initial sync or history.
// A merged watermark can end with the recipient's own outgoing message.
func noticeFor(state *clientpb.RuntimeState, chat *clientpb.ConversationState, event *clientpb.RuntimeEvent, after int64) *clientpb.RuntimeEvent {
	for i := len(chat.Messages) - 1; i >= 0; i-- {
		e := chat.Messages[i]
		if e.MsgId <= after {
			break
		}
		if e.MsgId > event.MessageId || e.SenderId == state.OwnerId || e.RevokedAtMs != 0 || e.MsgId <= chat.OwnRead.GetReadThrough() {
			continue
		}
		read := false
		for _, span := range chat.OwnRead.GetExtra() {
			if e.MsgId >= span.First && e.MsgId <= span.Last {
				read = true
				break
			}
		}
		if !read {
			return &clientpb.RuntimeEvent{Kind: clientpb.EventKind_REALTIME_NOTICE, PeerId: event.PeerId, GroupId: event.GroupId, MessageId: e.MsgId, EventId: event.EventId}
		}
	}
	return nil
}
