package call

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"net"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	callclient "github.com/nyan233/airim/service/call/client"
	"github.com/nyan233/airim/service/call/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

// Exercise the same JSON codec, generated method binding and signed RPC
// identity as gateway, without advertising a test node to any real gateway.
func TestGatewayWire(t *testing.T) {
	s, _ := fixture(t)
	s.relay = &relayControl{store: &testRelayStore{}}
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	addr := listener.Addr().String()
	port := listener.Addr().(*net.TCPAddr).Port
	if err = listener.Close(); err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(t.TempDir(), "services.json")
	if err = os.WriteFile(path, []byte(fmt.Sprintf(`[{"service":"call","ports":[{"kind":"rpc","port":%d}]}]`, port)), 0600); err != nil {
		t.Fatal(err)
	}
	secret := make([]byte, 32)
	rand.Read(secret)
	t.Setenv("AIRIM_RPC_IDENTITY_KEY", hex.EncodeToString(secret))
	t.Setenv("AIRIM_SERVICES_FILE", path)
	t.Setenv("AIRIM_BIND_HOST", "127.0.0.1")
	ctx, cancel := context.WithTimeout(metrics.WithRegistry(t.Context()), 10*time.Second)
	defer cancel()
	s.registerMetrics(ctx)
	s.stats.latest.Store(s.readSnapshot(ctx))
	ready := make(chan struct{})
	done := make(chan error, 1)
	go func() {
		done <- rpc.ServeWithLifecycle(ctx, ServiceName, (&rpcMethods{server: s}).RPCHandler(), rpc.Lifecycle{Ready: func() { close(ready) }})
	}()
	select {
	case <-ready:
	case err := <-done:
		t.Fatal(err)
	case <-ctx.Done():
		t.Fatal(ctx.Err())
	}
	defer func() {
		cancel()
		if err := <-done; err != nil {
			t.Error(err)
		}
	}()
	invoke := func(actor, method string, request any) *pb.CallResponse {
		t.Helper()
		c, err := rpc.StartRootCall(ctx, "gateway", "call-test")
		if err != nil {
			t.Fatal(err)
		}
		if actor != "" {
			c = rpc.WithIdentity(c, rpc.Identity{Type: "user", Key: actor, DeviceID: "test-" + actor, RBACKey: "im:" + actor})
		}
		b, err := jjs.Marshal(request)
		if err != nil {
			t.Fatal(err)
		}
		data, err := rpc.CallJSON(c, addr, ServiceName, method, b)
		if err != nil {
			t.Fatal(err)
		}
		r := &pb.CallResponse{}
		if err = jjs.Unmarshal(data, r); err != nil {
			t.Fatal(err)
		}
		return r
	}
	req := &pb.InviteRequest{PeerId: 2, RequestId: "0123456789abcdef"}
	assertCode(t, invoke("", "Invite", req).RPCError(), pb.ErrorCode_CALL_FORBIDDEN)
	c := invoke("1", "Invite", req).GetUpdate().GetCall()
	if c.GetPhase() != pb.Phase_RINGING || c.CallerId != 1 {
		t.Fatal("identity not propagated", c)
	}
	action := &pb.ActionRequest{CallId: c.CallId}
	if err = invoke("2", "Accept", action).RPCError(); err != nil {
		t.Fatal(err)
	}
	offer := &pb.SignalRequest{CallId: c.CallId, Signal: &pb.Signal{Kind: pb.SignalKind_OFFER, Seq: 1, Generation: 1, Sdp: "v=0\r\n"}}
	if err = invoke("1", "Signal", offer).RPCError(); err != nil {
		t.Fatal(err)
	}
	update := invoke("2", "Sync", &pb.SyncRequest{CallId: c.CallId}).Update
	if len(update.GetSignals()) != 1 || update.Signals[0].Sdp != offer.Signal.Sdp {
		t.Fatal("signal lost on JSON round trip")
	}
	if err = invoke("2", "Hangup", action).RPCError(); err != nil {
		t.Fatal(err)
	}
	admin, err := rpc.StartRootCall(ctx, "admin", "admin-relay-test")
	if err != nil {
		t.Fatal(err)
	}
	admin = rpc.WithIdentity(admin, rpc.Identity{Type: "admin", Key: "1", RBACKey: "admin:1"})
	relay, err := callclient.NewClient(addr).ManageRelay(admin, &pb.RelayRequest{})
	if err != nil || relay.GetState().GetPolicy().GetTotalQuota() != 32 {
		t.Fatalf("admin identity or policy missing: %v", err)
	}
	text, err := rpc.FetchMetrics(ctx, addr)
	if err != nil || !bytes.Contains(text, []byte("airim_call_active_calls 0\n")) {
		t.Fatalf("call usage unavailable over metrics RPC: %v", err)
	}
}
