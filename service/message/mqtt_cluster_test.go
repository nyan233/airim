package message

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"testing"
	"time"

	paho "github.com/eclipse/paho.mqtt.golang"
	"github.com/nyan233/airim/infra/rpc"

	"github.com/nyan233/airim/infra/database/dbtest"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/infra/session"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

// Uses fresh storage, independent WS/RPC ports so each
// connection's placement (including the takeover) is deterministic.
func TestProcessMQTTCluster(t *testing.T) {
	if os.Getenv("AIRIM_MQTT_INTEGRATION") != "1" {
		t.Skip("set AIRIM_MQTT_INTEGRATION=1 for the two-broker process test")
	}
	dbtest.Isolate(t)
	ctx, cancel := context.WithTimeout(t.Context(), 180*time.Second)
	defer cancel()
	dir := t.TempDir()
	root, err := filepath.Abs("../..")
	if err != nil {
		t.Fatal(err)
	}
	bin := filepath.Join(dir, "bin")
	if err := os.Mkdir(bin, 0700); err != nil {
		t.Fatal(err)
	}
	ext := ""
	if runtime.GOOS == "windows" {
		ext = ".exe"
	}
	build := func(mod string, args ...string) {
		t.Helper()
		cmd := exec.CommandContext(ctx, "go", append([]string{"build", "-buildvcs=false"}, args...)...)
		cmd.Dir = filepath.Join(root, mod)
		if out, err := cmd.CombinedOutput(); err != nil {
			t.Fatalf("build %s: %v %s", mod, err, out)
		}
	}
	build("infra", "-o", bin+string(os.PathSeparator), "./service/metakv", "./service/mqtt", "./cmd/mqttcheck")
	build("service/user", "-o", filepath.Join(bin, "user"+ext), "./cmd")
	port := func() int {
		t.Helper()
		l, err := net.Listen("tcp", "127.0.0.1:0")
		if err != nil {
			t.Fatal(err)
		}
		defer l.Close()
		return l.Addr().(*net.TCPAddr).Port
	}
	var registry []rpc.Service
	for _, name := range []string{"metakv", "user"} {
		registry = append(registry, rpc.Service{Service: name, Ports: []rpc.ServicePort{{Kind: "rpc", Port: port()}}})
	}
	type broker struct{ file, addr, url string }
	config := func(id string) broker {
		t.Helper()
		rpcPort, wsPort := port(), port()
		data, err := jjs.Marshal(append(registry, rpc.Service{Service: "mqtt", Ports: []rpc.ServicePort{{Kind: "rpc", Port: rpcPort}, {Kind: "mqtt_ws", Port: wsPort}}}))
		if err != nil {
			t.Fatal(err)
		}
		file := filepath.Join(dir, id+".json")
		if err := os.WriteFile(file, data, 0600); err != nil {
			t.Fatal(err)
		}
		return broker{file, fmt.Sprintf("127.0.0.1:%d", rpcPort), fmt.Sprintf("ws://127.0.0.1:%d/mqtt", wsPort)}
	}
	a, b := config("a"), config("b")
	for key, value := range map[string]string{
		"AIRIM_SERVICES_FILE": a.file, "AIRIM_BIND_HOST": "127.0.0.1", "AIRIM_ADVERTISE_HOST": "127.0.0.1",
		"AIRIM_USER_HOST":       "127.0.0.1",
		"AIRIM_MQTT_RPC_ADDRS":  a.addr + "," + b.addr,
		"AIRIM_METAKV_HOST":     "127.0.0.1",
		"AIRIM_MQTT_PUBLIC_URL": a.url, "AIRIM_MQTT_ADDR": "",
		"AIRIM_MQTT_TLS_CERT_FILE": "", "AIRIM_MQTT_TLS_KEY_FILE": "", "AIRIM_RPC_DENY_FROM_SERVICE": "",
		"AIRIM_LOG_LEVEL": "warn", "AIRIM_RPC_LOG_REQ_MAX_BYTES": "0", "AIRIM_RPC_LOG_RSP_MAX_BYTES": "0",
	} {
		t.Setenv(key, value)
	}
	start := func(name, id, file string) *exec.Cmd {
		t.Helper()
		cmd := exec.CommandContext(ctx, filepath.Join(bin, name+ext))
		cmd.Env = append(os.Environ(), "AIRIM_SERVICES_FILE="+file, "AIRIM_DATA_DIR="+filepath.Join(dir, id), "AIRIM_NODE_ID="+id)
		logs := new(bytes.Buffer)
		cmd.Stderr, cmd.Stdout = logs, logs
		if err := cmd.Start(); err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() {
			if cmd.ProcessState == nil {
				_ = cmd.Process.Kill()
				_ = cmd.Wait()
			}
			if t.Failed() {
				t.Logf("%s: %s", id, logs)
			}
		})
		return cmd
	}
	wait := func(label string, check func() bool) {
		t.Helper()
		deadline := time.Now().Add(24 * time.Second)
		for time.Now().Before(deadline) && ctx.Err() == nil {
			if check() {
				return
			}
			time.Sleep(60 * time.Millisecond)
		}
		t.Fatalf("timeout waiting for %s", label)
	}
	start("metakv", "metakv", a.file)
	startBroker := func(id string, v broker) *exec.Cmd {
		t.Helper()
		p := start("mqtt", id, v.file)
		// Use the container health check during startup. Once it succeeds the
		// original, long-lived client must also reconnect and verify the node ID.
		wait(id+" healthcheck", func() bool {
			check := exec.CommandContext(ctx, filepath.Join(bin, "mqttcheck"+ext), "-addr", v.addr)
			return check.Run() == nil
		})
		wait(id, func() bool {
			poll, stop := context.WithTimeout(ctx, time.Second)
			defer stop()
			status, err := mqtt.NewClient(v.addr).GetNodeStatus(poll, &mqttpb.NodeStatusRequest{})
			return err == nil && status.Ready && status.NodeId == id
		})
		return p
	}
	first := startBroker("mqtt-a", a)
	start("user", "user", a.file)
	wait("user ready", func() bool {
		found, err := rpc.Discover(ctx, "user")
		return err == nil && len(found) == 1
	})
	users := user.NewClient("")
	admin := rpc.WithHeaders(ctx, rpc.Headers{FromService: "admin"})
	codes, err := users.AdminGenerateInvitationCodes(admin, &userpb.AdminGenerateInvitationCodesRequest{CreatedByAdminId: 1})
	if err != nil {
		t.Fatal(err)
	}
	account := "routetest"
	password := codes.Invitations[0].Code + "-test"
	phone, err := users.Register(ctx, &userpb.RegisterRequest{Account: account, Password: password, InvitationCode: codes.Invitations[0].Code, DeviceInstanceId: "phone-install"})
	if err != nil {
		t.Fatal(err)
	}
	desktop, err := users.Login(ctx, &userpb.LoginRequest{Account: account, Password: password, DeviceInstanceId: "desktop-install"})
	if err != nil {
		t.Fatal(err)
	}
	uid := phone.Profile.Id
	if phone.SessionToken == desktop.SessionToken {
		t.Fatal("two devices sharing a session ID")
	}
	sessions, err := session.Open()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(sessions.Close)
	for _, auth := range []*userpb.AuthResponse{phone, desktop} {
		v, err := session.Get(ctx, sessions, auth.SessionToken)
		if err != nil {
			t.Fatal(err)
		}
		var identity userpb.InspectSessionResponse
		if v.GetType() != "user" || v.Key != fmt.Sprint(uid) || v.RbacKey != fmt.Sprintf("im:%d", uid) ||
			proto.Unmarshal(v.Data, &identity) != nil || identity.UserId != uid || identity.DeviceId != auth.DeviceId {
			t.Fatal("invalid device binding or quota subject")
		}
	}
	connect := func(node broker, auth *userpb.AuthResponse) (paho.Client, <-chan string) {
		t.Helper()
		proof, err := mqtt.NewConnectPassword(auth.DeviceId, auth.DeviceKey, time.Now())
		if err != nil {
			t.Fatal(err)
		}
		c := paho.NewClient(paho.NewClientOptions().AddBroker(node.url).SetClientID(auth.DeviceId).SetUsername(auth.DeviceId).SetPassword(proof).SetAutoReconnect(false).SetKeepAlive(10 * time.Second))
		if tok := c.Connect(); !tok.WaitTimeout(4*time.Second) || tok.Error() != nil {
			t.Fatalf("connect: %v", tok.Error())
		}
		t.Cleanup(func() { c.Disconnect(0) })
		ch := make(chan string, 8)
		tok := c.Subscribe(auth.MqttTopic, 1, func(_ paho.Client, m paho.Message) {
			var n mqttpb.Notification
			if proto.Unmarshal(m.Payload(), &n) == nil && n.EventType == "message.new" {
				ch <- n.EventId
			}
		})
		if !tok.WaitTimeout(4*time.Second) || tok.Error() != nil {
			t.Fatalf("subscribe: %v", tok.Error())
		}
		return c, ch
	}
	route := func(device string) *mqttpb.Device {
		t.Helper()
		res, err := mqtt.NewClient("").ListDevices(ctx, &mqttpb.ListDevicesRequest{UserId: uid})
		if err != nil {
			t.Fatal(err)
		}
		for _, r := range res.Devices {
			if r.DeviceId == device && r.Online {
				return r
			}
		}
		return nil
	}
	server := &Server{users: users, mqtt: mqtt.NewClient("")}
	server.direct.start(ctx, server.deliver)
	send := func(id string, expected ...<-chan string) {
		t.Helper()
		attempt, stop := context.WithTimeout(ctx, 5*time.Second)
		defer stop()
		server.direct.submit(directHint{eventID: id, kind: "message.new", userID: uid, peerID: 2, msgID: 11})
		wait("push finished", func() bool { return server.direct.pending.Load() == 0 })
		if server.direct.failed.Load() != 0 || server.direct.dropped.Load() != 0 {
			t.Fatalf("failed or dropped push %s", id)
		}
		for _, ch := range expected {
			select {
			case got := <-ch:
				if got != id {
					t.Fatalf("expected %s, got %s", id, got)
				}
			case <-attempt.Done():
				t.Fatalf("missing %s", id)
			}
		}
	}
	old, oldCh := connect(a, phone)
	_, otherCh := connect(a, desktop)
	wait("two routes on A", func() bool {
		return route(phone.DeviceId).GetNodeId() == "mqtt-a" && route(desktop.DeviceId).GetNodeId() == "mqtt-a"
	})
	initial := route(phone.DeviceId)
	startBroker("mqtt-b", b)
	send("before-move", oldCh, otherCh)
	wait("both brokers discoverable", func() bool { found, err := rpc.Discover(ctx, "mqtt"); return err == nil && len(found) == 2 })
	current, newCh := connect(b, phone)
	wait("device moved to B", func() bool {
		r := route(phone.DeviceId)
		return r.GetNodeId() == "mqtt-b" && r.ConnectionId != initial.ConnectionId && r.PresenceVersion > initial.PresenceVersion
	})
	wait("old connection closed", func() bool { return !old.IsConnectionOpen() })
	send("during-move", otherCh, newCh)
	select {
	case id := <-oldCh:
		t.Fatalf("old connection received %s", id)
	default:
	}
	send("split", otherCh, newCh)
	// Even when sent to the right node, a stale connection generation must
	// return an identifiable conflict and never reach the new socket.
	result, err := mqtt.NewClient(b.addr).Publish(ctx, &mqttpb.PublishRequest{
		UserId: uid, Targets: []*mqttpb.PublishTarget{{DeviceId: phone.DeviceId, ConnectionId: initial.ConnectionId}},
		Notification: &mqttpb.Notification{EventId: "old-generation", EventType: "message.new", SchemaVersion: 1},
	})
	if err != nil || len(result.Results) != 1 {
		t.Fatalf("stale generation publish: %v", err)
	}
	var conflict *rpc.RemoteError
	if !errors.As(result.Results[0].HintError(), &conflict) || conflict.Source != "mqtt" || conflict.Code != int32(mqttpb.ErrorCode_MQTT_VERSION_CONFLICT) {
		t.Fatalf("wanted MQTT version conflict, got %v", result.Results[0].Status)
	}
	t.Log("A to B takeover, stale generation rejection and split delivery passed")
	// Management can land on A while the live socket belongs to B. An old
	// request must not undo a reconnect to the same broker.
	manager := mqtt.NewClient(a.addr)
	active := route(phone.DeviceId)
	disconnect := &mqttpb.DeviceRequest{UserId: uid, DeviceId: phone.DeviceId, ConnectionId: active.ConnectionId}
	if _, err := manager.DisconnectDevice(ctx, disconnect); err != nil {
		t.Fatal(err)
	}
	wait("remote disconnect closed B", func() bool { return !current.IsConnectionOpen() && route(phone.DeviceId) == nil })
	current, newCh = connect(b, phone)
	wait("phone reconnected on B", func() bool { return route(phone.DeviceId).GetNodeId() == "mqtt-b" })
	if _, err := manager.DisconnectDevice(ctx, disconnect); !errors.As(err, &conflict) || conflict.Code != int32(mqttpb.ErrorCode_MQTT_VERSION_CONFLICT) {
		t.Fatalf("old disconnect should conflict: %v", err)
	}
	send("after-remote-disconnect", otherCh, newCh)
	for _, operation := range []string{"revoke", "unregister"} {
		extra, err := users.Login(ctx, &userpb.LoginRequest{Account: account, Password: password, DeviceInstanceId: operation + "-install"})
		if err != nil {
			t.Fatal(err)
		}
		client, _ := connect(b, extra)
		wait(operation+" device online", func() bool { return route(extra.DeviceId).GetNodeId() == "mqtt-b" })
		req := &mqttpb.DeviceRequest{UserId: uid, DeviceId: extra.DeviceId}
		if operation == "revoke" {
			_, err = manager.RevokeDevice(ctx, req)
		} else {
			_, err = manager.Unregister(ctx, req)
		}
		if err != nil {
			t.Fatal(err)
		}
		wait("remote "+operation, func() bool { return !client.IsConnectionOpen() && route(extra.DeviceId) == nil })
	}
	t.Log("remote disconnect, stale generation, revoke and unregister passed")
	if err := first.Process.Kill(); err != nil {
		t.Fatal(err)
	}
	// Reap the previous process before attempting to bind the same two ports.
	_ = first.Wait()
	startBroker("mqtt-a", a)
	if route(desktop.DeviceId) == nil {
		t.Fatal("startup unexpectedly swept devices")
	}
	send("survivor", newCh)
	wait("failed delivery repaired stale socket", func() bool { return route(desktop.DeviceId) == nil })
	current.Disconnect(100)
	wait("device offline", func() bool { return route(phone.DeviceId) == nil })
	_, lastCh := connect(b, phone)
	wait("device reconnected", func() bool { return route(phone.DeviceId).GetNodeId() == "mqtt-b" })
	if _, err := users.Logout(ctx, &userpb.LogoutRequest{SessionToken: phone.SessionToken}); err != nil {
		t.Fatal(err)
	}
	activeDevices, err := users.ListActiveSessionDevices(ctx, &userpb.ActiveSessionDevicesRequest{DeviceIds: []string{phone.DeviceId}})
	if err != nil || len(activeDevices.DeviceIds) > 0 {
		t.Fatalf("logged out device still eligible: %v", err)
	}
	send("after-logout")
	select {
	case got := <-lastCh:
		t.Fatalf("logged out phone received %s", got)
	case <-time.After(250 * time.Millisecond):
	}
	t.Log("stale A repaired on demand, B retained its route and delivered until disconnect")
}
