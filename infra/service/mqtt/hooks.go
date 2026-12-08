package main

import (
	"context"
	"errors"
	"net"
	"time"

	mochi "github.com/mochi-mqtt/server/v2"
	"github.com/mochi-mqtt/server/v2/packets"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

type deviceHook struct {
	mochi.HookBase
	s *Server
}

func (h *deviceHook) ID() string { return "airim-device" }
func (h *deviceHook) Provides(b byte) bool {
	return b == mochi.OnConnect || b == mochi.OnConnectAuthenticate || b == mochi.OnSessionEstablished || b == mochi.OnDisconnect || b == mochi.OnACLCheck || b == mochi.OnPublishDropped
}
func (h *deviceHook) OnConnect(cl *mochi.Client, pk packets.Packet) error {
	w, ok := cl.Net.Conn.(*wsConn)
	if !ok || !h.s.ready.Load() || !pk.Connect.Clean || pk.Connect.WillFlag || pk.Properties.SessionExpiryInterval != 0 || (pk.ProtocolVersion != 4 && pk.ProtocolVersion != 5) || pk.Connect.Keepalive == 0 || pk.Connect.Keepalive > 300 || !mqttclient.DeviceIDPattern.MatchString(pk.Connect.ClientIdentifier) || string(pk.Connect.Username) != pk.Connect.ClientIdentifier || len(pk.Connect.Password) > 1024 {
		return packets.ErrNotAuthorized
	}
	select {
	case h.s.handshakes <- struct{}{}:
		w.release = func() { <-h.s.handshakes }
	case <-time.After(5 * time.Second):
		return packets.ErrServerBusy
	}
	return nil
}
func (h *deviceHook) OnConnectAuthenticate(cl *mochi.Client, pk packets.Packet) (accepted bool) {
	defer func() {
		if !accepted {
			h.s.authRejected.Add(1)
		}
	}()
	w, ok := cl.Net.Conn.(*wsConn)
	if !ok {
		return false
	}
	var credentials mqttclient.ConnectCredentials
	if err := jjs.Unmarshal(pk.Connect.Password, &credentials); err != nil {
		return false
	}
	s := h.s
	s.mu.Lock()
	defer s.mu.Unlock()
	if !s.ready.Load() {
		return false
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	d, err := s.store.authenticate(ctx, cl.ID, credentials, time.Now())
	if err != nil {
		s.failLocked(err)
		return false
	}
	conn, err := randomHex("c_")
	if err != nil {
		s.failLocked(err)
		return false
	}
	w.deviceID, w.userID, w.keyVersion, w.connectionID, w.client = d.DeviceId, d.UserId, d.KeyVersion, conn, cl
	w.topic = mqttclient.DeviceTopic(d.UserId, d.DeviceId)
	s.pending[d.DeviceId] = w
	return true
}
func (h *deviceHook) OnSessionEstablished(cl *mochi.Client, pk packets.Packet) {
	w, ok := cl.Net.Conn.(*wsConn)
	if !ok {
		cl.Stop(packets.ErrNotAuthorized)
		return
	}
	defer w.finishHandshake()
	s := h.s
	s.mu.Lock()
	defer s.mu.Unlock()
	if !s.ready.Load() {
		cl.Stop(packets.ErrServerUnavailable)
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	_, err := s.store.online(ctx, w.deviceID, w.keyVersion, w.connectionID, s.nodeID)
	if err != nil {
		s.failLocked(err)
		cl.Stop(packets.ErrNotAuthorized)
		return
	}
	if old := s.active[w.deviceID]; old != nil {
		old.active.Store(false)
	}
	s.active[w.deviceID] = w
	delete(s.pending, w.deviceID)
	w.active.Store(true)
}
func (h *deviceHook) OnDisconnect(cl *mochi.Client, err error, expire bool) {
	w, ok := cl.Net.Conn.(*wsConn)
	if !ok || w.deviceID == "" {
		return
	}
	// Wait until any replacing handshake has finished updating Mochi's client
	// map. The old attach loop must observe the takeover marker before cleanup.
	h.s.mu.Lock()
	pending := h.s.pending[w.deviceID]
	h.s.mu.Unlock()
	if pending != nil && pending != w {
		<-pending.handshakeDone
	}
}
func (h *deviceHook) OnACLCheck(cl *mochi.Client, topic string, write bool) bool {
	if cl.Net.Inline {
		return true
	}
	w, ok := cl.Net.Conn.(*wsConn)
	return ok && !write && h.s.ready.Load() && w.active.Load() && !cl.Closed() && topic == w.topic
}
func (h *deviceHook) OnPublishDropped(*mochi.Client, packets.Packet) { h.s.dropped.Add(1) }

func (s *Server) closedConnection(w *wsConn, cause error) {
	// Serialize cleanup with client-map replacement. attachClient can return
	// before its normal session cleanup when sending CONNACK fails.
	s.handshakes <- struct{}{}
	defer func() { <-s.handshakes }()
	s.mu.Lock()
	defer s.mu.Unlock()
	w.active.Store(false)
	if w.deviceID == "" {
		return
	}
	if current, ok := s.broker.Clients.Get(w.deviceID); ok && current == w.client && current.Closed() {
		s.broker.UnsubscribeClient(current)
		current.ClearInflights()
		s.broker.Clients.Delete(w.deviceID)
	}
	if s.pending[w.deviceID] == w {
		delete(s.pending, w.deviceID)
	}
	if pending := s.pending[w.deviceID]; pending != nil && pending != w {
		return
	}
	current := s.active[w.deviceID]
	if current == nil {
		return
	}
	// A failed replacement may already have closed the previous client. Its
	// skipped callback is reconciled here without deleting a newer generation.
	if current != w && !current.client.Closed() {
		return
	}
	delete(s.active, w.deviceID)
	current.active.Store(false)
	if s.fatal != nil {
		return
	}
	reason := pb.PresenceReason_DISCONNECTED
	var netErr net.Error
	if errors.As(cause, &netErr) && netErr.Timeout() {
		reason = pb.PresenceReason_KEEPALIVE_TIMEOUT
	}
	if !s.ready.Load() {
		reason = pb.PresenceReason_SERVER_SHUTDOWN
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	s.failLocked(s.store.offline(ctx, current.deviceID, current.connectionID, reason))
}
