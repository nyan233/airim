package main

import (
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
)

type testWire struct{ sent [][]byte }

func (w *testWire) WriteBinary(b []byte) error      { w.sent = append(w.sent, b); return nil }
func (w *testWire) SetReadDeadline(time.Time) error { return nil }
func (w *testWire) Abort(error)                     {}

func TestCloseConnectionTargetsOnlyOriginalSocket(t *testing.T) {
	s := newServer(nil, "mqtt-a")
	s.ready.Store(true)
	id := "d_" + strings.Repeat("a", 32)
	w := &wsConn{wire: &testWire{}, deviceSession: deviceSession{deviceID: id, connectionID: "c_" + strings.Repeat("b", 32)}}
	w.listener = &wsListener{s: s}
	w.listener.wg.Add(1)
	s.active[id] = w
	ref := &pb.ConnectionRef{NodeId: s.nodeID, DeviceId: id, ConnectionId: w.connectionID}
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "mqtt"})
	if res, err := s.CloseConnection(t.Context(), ref); err != nil || res.GetStatus().GetCode() != int32(pb.ErrorCode_MQTT_FORBIDDEN) {
		t.Fatalf("untrusted caller: %v %v", res, err)
	}
	ref.NodeId = "mqtt-b"
	if res, err := s.CloseConnection(ctx, ref); err != nil || res.GetStatus().GetCode() != int32(pb.ErrorCode_MQTT_VERSION_CONFLICT) {
		t.Fatalf("misrouted notification: %v %v", res, err)
	}
	ref.NodeId = s.nodeID
	check := func() {
		t.Helper()
		if res, err := s.CloseConnection(ctx, ref); err != nil || res.GetStatus() == nil || res.RPCError() != nil {
			t.Fatalf("close: %v %v", res, err)
		}
	}
	ref.ConnectionId = "c_" + strings.Repeat("c", 32)
	check()
	if w.closed.Load() || s.active[id] != w {
		t.Fatal("stale close dropped the replacement")
	}
	ref.ConnectionId = w.connectionID
	check()
	check()
	w.listener.wg.Wait()
	if !w.closed.Load() || s.active[id] != nil {
		t.Fatal("original connection still active")
	}
}
