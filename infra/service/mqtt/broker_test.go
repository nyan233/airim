package main

import (
	"bytes"
	"fmt"
	"net"
	"sync"
	"testing"
	"time"

	"github.com/DrmagicE/gmqtt/pkg/codes"
	"github.com/DrmagicE/gmqtt/pkg/packets"
	"github.com/gorilla/websocket"
	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/infra/session"
)

func encodeMQTT(t *testing.T, p packets.Packet) []byte {
	t.Helper()
	var buf bytes.Buffer
	if err := p.Pack(&buf); err != nil {
		t.Fatal(err)
	}
	return buf.Bytes()
}

func readMQTT5(t *testing.T, b []byte) packets.Packet {
	t.Helper()
	r := packets.NewReader(bytes.NewReader(b))
	r.SetVersion(packets.Version5)
	p, err := r.ReadPacket()
	if err != nil {
		t.Fatal(err)
	}
	return p
}

func TestValkeyFailureRejectsOnlyNewConnect(t *testing.T) {
	configureTestValkey(t)
	dbtest.Isolate(t)
	ctx := t.Context()
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	if err := orm.Migrate(ctx, schemaStatements...); err != nil {
		t.Fatal(err)
	}
	s := newServer(&databaseStore{orm: orm}, "test")
	s.ready.Store(true)
	device, err := s.Register(ctx, &pb.RegisterRequest{UserId: 1, RegistrationId: "nonce-outage"})
	if err != nil || device.RPCError() != nil {
		t.Fatalf("register: %v %v", err, device.GetStatus())
	}
	id := device.Device.DeviceId
	old := &wsConn{}
	s.active[id] = old
	s.store.cache, err = session.Open()
	if err != nil {
		t.Fatal(err)
	}
	s.store.cache.Close() // Force the nonce write to fail after signature verification.
	for version, code := range map[packets.Version]codes.Code{packets.Version311: codes.V3ServerUnavaliable, packets.Version5: codes.ServerUnavailable} {
		password, err := mqttclient.NewConnectPassword(id, device.DeviceKey, time.Now())
		if err != nil {
			t.Fatal(err)
		}
		wire := new(testWire)
		accepted := s.connect(&wsConn{wire: wire}, &packets.Connect{
			Version: version, KeepAlive: 10, CleanStart: true, ClientID: []byte(id),
			UsernameFlag: true, Username: []byte(id), PasswordFlag: true, Password: []byte(password),
		})
		want := encodeMQTT(t, &packets.Connack{Version: version, Code: code})
		if accepted || len(wire.sent) != 1 || !bytes.Equal(wire.sent[0], want) {
			t.Fatalf("CONNECT v%d: expected server unavailable, got %x", version, wire.sent)
		}
		if !s.ready.Load() || s.fatal != nil || s.active[id] != old || old.closed.Load() {
			t.Fatal("failed nonce write disrupted the live connection")
		}
	}
}

func TestPacketBoundaries(t *testing.T) {
	for _, bad := range [][]byte{
		{0x10, 0x80, 0}, // overlong encoding
		{0x10, 0x80, 0x80, 0x80, 0x80},
		{0x10, 0x80, 0x80, 0x10}, // length alone reaches the packet limit
	} {
		if _, err := packetSize(bad); err == nil {
			t.Fatalf("accepted %x", bad)
		}
	}
	b := append([]byte{0x82, 0x81, 1}, make([]byte, 129)...)
	for i := 0; i < len(b); i++ {
		if n, err := packetSize(b[:i]); n != 0 || err != nil {
			t.Fatalf("incomplete packet at %d: %d %v", i, n, err)
		}
	}
	if n, err := packetSize(append(b, 0xc0, 0)); n != len(b) || err != nil {
		t.Fatalf("first packet: %d %v", n, err)
	}
	if _, err := decodePacket([]byte{0xc0, 0}, 0); err == nil {
		t.Fatal("ping before CONNECT")
	}
	for _, bad := range [][]byte{{0x10, 0}, {0x81, 0}, {0x40, 1, 1}, {0xc0, 1, 0}, {0x30, 4, 0, 1, 'a', 1}} {
		if _, err := decodePacket(bad, packets.Version311); err == nil {
			t.Fatalf("accepted %x", bad)
		}
	}
}

func TestMQTT5DeviceSubscriptionAndBackpressure(t *testing.T) {
	s := newServer(nil, "mqtt-a")
	wire := new(testWire)
	w := &wsConn{wire: wire, deviceSession: deviceSession{
		version: packets.Version5, deviceID: "device", topic: "device/events", limit: 1, keepAlive: time.Minute,
	}}
	s.active[w.deviceID] = w
	sub := &packets.Subscribe{Version: packets.Version5, PacketID: 5,
		Properties: &packets.Properties{SubscriptionIdentifier: []uint32{17}},
		Topics: []packets.Topic{
			{Name: "other/events"}, {Name: "device/#"}, {Name: "$share/group/device/events"},
			{Name: w.topic, SubOptions: packets.SubOptions{Qos: 2}},
		},
	}
	if !s.handle(w, encodeMQTT(t, sub)) {
		t.Fatal("subscribe")
	}
	ack := readMQTT5(t, wire.sent[0]).(*packets.Suback)
	if ack.PacketID != 5 || !bytes.Equal(ack.Payload, []byte{codes.NotAuthorized, codes.NotAuthorized, codes.NotAuthorized, 1}) || !w.subscribed {
		t.Fatalf("unexpected SUBACK %v", ack)
	}
	w.nextID = 65535
	if err := w.publish([]byte("go")); err != nil {
		t.Fatal(err)
	}
	// The codec decodes client PUBLISH packets only. Check the server-only
	// subscription identifier, wrapped nonzero packet ID and payload on the wire.
	want := []byte("\x32\x16\x00\x0ddevice/events\x00\x01\x02\x0b\x11go")
	if !bytes.Equal(wire.sent[1], want) {
		t.Fatalf("PUBLISH %x", wire.sent[1])
	}
	if !s.handle(w, []byte{0x40, 2, 0, 2}) || w.publish(nil) == nil || len(wire.sent) != 2 {
		t.Fatal("unrelated ACK released receive window")
	}
	if !s.handle(w, []byte{0x40, 3, 0, 1, codes.NotAuthorized}) || len(w.inflight) != 0 || s.dropped.Load() != 1 {
		t.Fatal("negative ACK not accounted for")
	}
	w.maxPacket = 4
	if w.publish(nil) == nil || len(w.inflight) != 0 || len(wire.sent) != 2 {
		t.Fatal("oversize publish entered receive window")
	}
	w.maxPacket = 0
	if err := w.publish(nil); err != nil {
		t.Fatal(err)
	}
	unsub := &packets.Unsubscribe{Version: packets.Version5, PacketID: 6, Topics: []string{w.topic, w.topic}}
	if !s.handle(w, encodeMQTT(t, unsub)) || w.subscribed {
		t.Fatal("unsubscribe")
	}
	ua := readMQTT5(t, wire.sent[3]).(*packets.Unsuback)
	if ua.PacketID != 6 || !bytes.Equal(ua.Payload, []byte{codes.Success, codes.NoSubscriptionExisted}) {
		t.Fatalf("unexpected UNSUBACK %v", ua)
	}
}

// A socket with an incomplete CONNECT can be closed by the peer, by a
// protocol error or by service shutdown. All paths must release it once.
func TestListenerDrainWithPartialPackets(t *testing.T) {
	s := newServer(nil, "mqtt-a")
	s.ready.Store(true)
	addr := fmt.Sprintf("127.0.0.1:%d", testPort(t))
	l, err := listenWS(s, addr, nil)
	if err != nil {
		t.Fatal(err)
	}
	stop := sync.OnceValue(l.Close)
	t.Cleanup(func() { _ = stop() })
	d := websocket.Dialer{Subprotocols: []string{"mqtt"}, HandshakeTimeout: 3 * time.Second}
	var clients []*websocket.Conn
	for range 16 {
		c, _, err := d.Dial("ws://"+addr+"/mqtt", nil)
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() { _ = c.Close() })
		if err := c.WriteMessage(websocket.BinaryMessage, []byte{0x10, 0x80}); err != nil {
			t.Fatal(err)
		}
		clients = append(clients, c)
	}
	var peers sync.WaitGroup
	for i, c := range clients {
		if i%3 == 0 {
			continue
		}
		peers.Go(func() {
			if i%3 == 1 {
				_ = c.WriteMessage(websocket.BinaryMessage, []byte{0})
			}
			_ = c.Close()
		})
	}
	if err := stop(); err != nil {
		t.Fatal(err)
	}
	peers.Wait()
	if len(l.conns) != 0 || len(s.active) != 0 {
		t.Fatal("closed sockets remain registered")
	}
}

// Exercise a split CONNECT, two MQTT packets in one WS message, then expiry
// without any further MQTT control packet. The process test checks PG presence.
func checkMQTT5Connection(t *testing.T, url string, d *pb.RegisterResponse, password string) {
	t.Helper()
	dialer := websocket.Dialer{Subprotocols: []string{"mqtt"}, HandshakeTimeout: 3 * time.Second}
	c, _, err := dialer.Dial(url, nil)
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	if c.Subprotocol() != "mqtt" {
		t.Fatal("missing MQTT subprotocol")
	}
	send := func(b []byte) {
		t.Helper()
		if err := c.WriteMessage(websocket.BinaryMessage, b); err != nil {
			t.Fatal(err)
		}
	}
	read := func() packets.Packet {
		t.Helper()
		if err := c.SetReadDeadline(time.Now().Add(4 * time.Second)); err != nil {
			t.Fatal(err)
		}
		typ, b, err := c.ReadMessage()
		if err != nil || typ != websocket.BinaryMessage {
			t.Fatalf("WS read %d %v", typ, err)
		}
		return readMQTT5(t, b)
	}
	id := []byte(d.Device.DeviceId)
	raw := encodeMQTT(t, &packets.Connect{
		Version: 5, ProtocolLevel: 5, ProtocolName: []byte("MQTT"), KeepAlive: 1, CleanStart: true,
		ClientID: id, UsernameFlag: true, Username: id, PasswordFlag: true, Password: []byte(password),
		Properties: &packets.Properties{ReceiveMaximum: new(uint16(1))},
	})
	send(raw[:1])
	send(raw[1:])
	ack := read().(*packets.Connack)
	if ack.Code != codes.Success || ack.SessionPresent || ack.Properties.MaximumQoS == nil || *ack.Properties.MaximumQoS != 1 {
		t.Fatalf("CONNACK %v", ack)
	}
	sub := encodeMQTT(t, &packets.Subscribe{Version: 5, PacketID: 7, Topics: []packets.Topic{{Name: d.Topic, SubOptions: packets.SubOptions{Qos: 1}}}})
	send(append(sub, 0xc0, 0))
	if p := read().(*packets.Suback); p.PacketID != 7 || !bytes.Equal(p.Payload, []byte{1}) {
		t.Fatalf("SUBACK %v", p)
	}
	if _, ok := read().(*packets.Pingresp); !ok {
		t.Fatal("missing PINGRESP")
	}
	start := time.Now()
	_, _, err = c.ReadMessage()
	if timeout, ok := err.(net.Error); err == nil || ok && timeout.Timeout() || time.Since(start) < time.Second {
		t.Fatalf("expected broker keepalive timeout, got %v after %s", err, time.Since(start))
	}
}
