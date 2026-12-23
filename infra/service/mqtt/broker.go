package main

import (
	"bytes"
	"context"
	"errors"
	"log/slog"
	"time"

	"github.com/DrmagicE/gmqtt/pkg/codes"
	"github.com/DrmagicE/gmqtt/pkg/packets"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

// Clean sessions only. A connection owns one topic. Under Server.mu, the
// broker and RPC publishers agree on the generation, subscription and PUBACKs.
type deviceSession struct {
	deviceID, connectionID, topic string
	userID                        int64
	version                       byte
	keepAlive                     time.Duration
	subscribed                    bool
	qos                           byte
	subscriptionID                uint32
	maxPacket                     uint32
	limit, nextID                 uint16
	inflight                      map[uint16]struct{}
}

const maxInflight = 64

// A WS message may contain a fraction of a packet or several packets. Never
// ask the codec to allocate a body until the complete, bounded packet arrived.
func packetSize(b []byte) (int, error) {
	n := 0
	for i := 1; i <= 4; i++ {
		if i >= len(b) {
			return 0, nil
		}
		n |= int(b[i]&127) << uint(7*(i-1))
		if n+i+1 > maxPacketBytes {
			return 0, codes.ErrMalformed
		}
		if b[i]&128 == 0 {
			if i > 1 && b[i] == 0 {
				return 0, codes.ErrMalformed
			}
			if len(b) < n+i+1 {
				return 0, nil
			}
			return n + i + 1, nil
		}
	}
	return 0, codes.ErrMalformed
}

func decodePacket(raw []byte, version byte) (p packets.Packet, err error) {
	// Confine unexpected decoder failures to the peer that supplied the bytes.
	defer func() {
		if recover() != nil {
			p = nil
			err = codes.ErrMalformed
		}
	}()
	typ := raw[0] >> 4
	if (typ == packets.CONNECT) != (version == 0) {
		return nil, codes.ErrProtocol
	}
	i := 1
	for raw[i]&128 != 0 {
		i++
	}
	body := raw[i+1:]
	fh := &packets.FixHeader{PacketType: typ, Flags: raw[0] & 15, RemainLength: len(body)}
	switch typ {
	case packets.CONNECT:
		if len(body) < 10 || body[6] != packets.Version311 && body[6] != packets.Version5 {
			return nil, codes.ErrProtocol
		}
		version = body[6]
	case packets.SUBSCRIBE, packets.UNSUBSCRIBE:
		if fh.Flags != 2 {
			return nil, codes.ErrMalformed
		}
	case packets.PUBACK:
		if fh.Flags != 0 || len(body) < 2 || version == packets.Version311 && len(body) != 2 {
			return nil, codes.ErrMalformed
		}
		// MQTT 5 permits a reason without a following zero property length.
		if len(body) == 3 {
			body = append(body[:3:3], 0)
			fh.RemainLength++
		}
	case packets.PINGREQ:
		if fh.Flags != 0 || len(body) != 0 {
			return nil, codes.ErrMalformed
		}
	case packets.DISCONNECT:
		if version == packets.Version311 && len(body) != 0 {
			return nil, codes.ErrMalformed
		}
		if len(body) == 1 {
			body = append(body[:1:1], 0)
			fh.RemainLength++
		}
	default:
		// This is an outbound-only notification broker, never a client publisher.
		return nil, codes.ErrProtocol
	}
	return packets.NewPacket(fh, version, bytes.NewReader(body))
}

func (w *wsConn) send(p packets.Packet) error {
	var buf bytes.Buffer
	if err := p.Pack(&buf); err != nil {
		return err
	}
	if w.maxPacket != 0 && uint32(buf.Len()) > w.maxPacket {
		return codes.ErrMalformed
	}
	return w.wire.WriteBinary(buf.Bytes())
}

func (s *Server) handle(w *wsConn, raw []byte) bool {
	packet, err := decodePacket(raw, w.version)
	if err != nil {
		return false
	}
	if connect, ok := packet.(*packets.Connect); ok {
		return s.connect(w, connect)
	}
	if w.wire.SetReadDeadline(time.Now().Add(w.keepAlive)) != nil {
		return false
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if w.closed.Load() || s.active[w.deviceID] != w {
		return false
	}
	switch p := packet.(type) {
	case *packets.Pingreq:
		return w.send(&packets.Pingresp{}) == nil
	case *packets.Subscribe:
		if p.PacketID == 0 || len(p.Topics) == 0 {
			return false
		}
		ack := &packets.Suback{Version: w.version, PacketID: p.PacketID}
		var subID uint32
		if p.Properties != nil && len(p.Properties.SubscriptionIdentifier) > 0 {
			ids := p.Properties.SubscriptionIdentifier
			if len(ids) != 1 || ids[0] == 0 {
				return false
			}
			subID = ids[0]
		}
		for _, t := range p.Topics {
			if t.RetainHandling > 2 || t.Qos > 2 {
				return false
			}
			code := byte(packets.SubscribeFailure)
			if w.version == packets.Version5 {
				code = codes.NotAuthorized
			}
			if t.Name == w.topic {
				if !w.subscribed {
					s.trackSubscription(w)
				}
				w.qos = min(t.Qos, packets.Qos1)
				w.subscriptionID = subID
				code = w.qos
			}
			ack.Payload = append(ack.Payload, code)
		}
		return w.send(ack) == nil
	case *packets.Unsubscribe:
		if p.PacketID == 0 || len(p.Topics) == 0 {
			return false
		}
		ack := &packets.Unsuback{Version: w.version, PacketID: p.PacketID}
		for _, t := range p.Topics {
			code := codes.NoSubscriptionExisted
			if t == w.topic && w.subscribed {
				s.releaseSubscriptions(w)

				code = codes.Success
			}
			if w.version == packets.Version5 {
				ack.Payload = append(ack.Payload, code)
			}
		}
		return w.send(ack) == nil
	case *packets.Puback:
		if p.PacketID == 0 {
			return false
		}
		if _, ok := w.inflight[p.PacketID]; ok {
			delete(w.inflight, p.PacketID)
			if p.Code >= 0x80 {
				s.dropped.Add(1)
			}
		}
		return true
	default:
		return false
	}
}

func validConnect(p *packets.Connect) bool {
	if !p.CleanStart || p.WillFlag || p.WillRetain || p.WillQos != 0 || p.KeepAlive == 0 || p.KeepAlive > 300 {
		return false
	}
	if !p.UsernameFlag || !p.PasswordFlag || len(p.Password) > 1024 ||
		!mqttclient.DeviceIDPattern.Match(p.ClientID) || !bytes.Equal(p.Username, p.ClientID) {
		return false
	}
	if a := p.Properties; a != nil {
		if a.SessionExpiryInterval != nil && *a.SessionExpiryInterval != 0 ||
			len(a.AuthMethod) > 0 || len(a.AuthData) > 0 ||
			a.ReceiveMaximum != nil && *a.ReceiveMaximum == 0 ||
			a.MaximumPacketSize != nil && *a.MaximumPacketSize == 0 {
			return false
		}
	}
	return true
}

func (s *Server) connect(w *wsConn, p *packets.Connect) bool {
	w.version = p.Version
	ack := &packets.Connack{Version: p.Version}
	deny := func(err error) bool {
		s.authRejected.Add(1)
		var v3, v5 codes.Code = codes.V3NotAuthorized, codes.NotAuthorized
		var f *fault
		if errors.As(err, &f) && f.code == pb.ErrorCode_MQTT_BUSY {
			v3, v5 = codes.V3ServerUnavaliable, codes.ServerUnavailable
		}
		ack.Code = v3
		if p.Version == packets.Version5 {
			ack.Code = v5
		}
		_ = w.send(ack)
		return false
	}
	var credentials mqttclient.ConnectCredentials
	if !validConnect(p) || jjs.Unmarshal(p.Password, &credentials) != nil {
		return deny(nil)
	}
	id := string(p.ClientID)
	var previous *pb.ConnectionRef
	defer func() { s.closeInvalidated(previous) }()
	s.mu.Lock()
	defer s.mu.Unlock()
	if !s.ready.Load() || w.closed.Load() || len(s.active) >= maxDevices && s.active[id] == nil {
		return deny(nil)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	d, err := s.store.authenticate(ctx, id, credentials, time.Now())
	if err != nil {
		s.failLocked(err)
		return deny(err)
	}
	conn, err := randomHex("c_")
	if err != nil {
		s.failLocked(err)
		return deny(err)
	}
	previous, err = s.store.online(ctx, id, d.KeyVersion, conn)
	if err != nil {
		s.failLocked(err)
		return deny(err)
	}
	if old := s.active[id]; old != nil {
		s.dropLocked(old)
	}
	w.userID, w.deviceID, w.connectionID = d.UserId, id, conn
	w.topic = mqttclient.DeviceTopic(d.UserId, id)
	w.keepAlive = time.Duration(p.KeepAlive) * 1500 * time.Millisecond
	w.limit = maxInflight
	if a := p.Properties; a != nil {
		if a.ReceiveMaximum != nil {
			w.limit = min(*a.ReceiveMaximum, uint16(maxInflight))
		}
		if a.MaximumPacketSize != nil {
			w.maxPacket = *a.MaximumPacketSize
		}
	}
	if p.Version == packets.Version5 {
		ack.Properties = &packets.Properties{
			MaximumQoS:           new(byte(1)),
			RetainAvailable:      new(byte),
			WildcardSubAvailable: new(byte),
			SharedSubAvailable:   new(byte),
			MaximumPacketSize:    new(uint32(maxPacketBytes)),
		}
	}
	// Install before acknowledging. A failed CONNACK still needs conditional
	// offline cleanup, even if the socket closed while PostgreSQL was busy.
	s.active[id] = w
	return !w.closed.Load() && w.wire.SetReadDeadline(time.Now().Add(w.keepAlive)) == nil && w.send(ack) == nil
}

func (w *wsConn) publish(data []byte) error {
	p := &packets.Publish{Version: w.version, Qos: w.qos, TopicName: []byte(w.topic), Payload: data}
	if w.subscriptionID != 0 {
		p.Properties = &packets.Properties{SubscriptionIdentifier: []uint32{w.subscriptionID}}
	}
	if p.Qos == 1 {
		if len(w.inflight) >= int(w.limit) {
			return reject(pb.ErrorCode_MQTT_BUSY, "device notification queue full")
		}
		for {
			w.nextID++
			if w.nextID == 0 {
				continue
			}
			if _, used := w.inflight[w.nextID]; !used {
				break
			}
		}
		p.PacketID = w.nextID
	}
	if err := w.send(p); err != nil {
		return err
	}
	if p.Qos == 1 {
		if w.inflight == nil {
			w.inflight = make(map[uint16]struct{})
		}
		w.inflight[p.PacketID] = struct{}{}
	}
	return nil
}

func (s *Server) disconnected(w *wsConn) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if w.deviceID == "" || s.active[w.deviceID] != w {
		return
	}
	s.releaseSubscriptions(w)
	delete(s.active, w.deviceID)
	if s.fatal != nil {
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	_, err := s.store.offline(ctx, &pb.ConnectionRef{NodeId: s.nodeID, DeviceId: w.deviceID, ConnectionId: w.connectionID})
	if err != nil && !errors.Is(err, context.Canceled) {
		slog.Warn("MQTT device offline update failed", "error", err)
	}
}
