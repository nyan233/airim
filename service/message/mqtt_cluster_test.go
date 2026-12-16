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
	db "github.com/nyan233/airim/infra/service/database/client"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/infra/session"
	"github.com/nyan233/airim/service/message/client/model"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

// Uses fresh storage, real MQ delivery and independent WS/RPC ports so each
// connection's placement (including the takeover) is deterministic.
func TestProcessMQTTCluster(t *testing.T) {
	if os.Getenv("AIRIM_MQTT_INTEGRATION") != "1" {
		t.Skip("set AIRIM_MQTT_INTEGRATION=1 for the two-broker process test")
	}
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
	build("infra", "-o", bin+string(os.PathSeparator), "./service/metakv", "./service/database", "./service/mq", "./service/mqtt")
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
	for _, name := range []string{"metakv", "database", "mq", "user"} {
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
		"AIRIM_DATABASE_HOST": "127.0.0.1", "AIRIM_MQ_HOST": "127.0.0.1", "AIRIM_USER_HOST": "127.0.0.1",
		"AIRIM_MQTT_RPC_ADDRS":  a.addr + "," + b.addr,
		"AIRIM_METAKV_HOST":     "127.0.0.1",
		"AIRIM_MQTT_PUBLIC_URL": a.url, "AIRIM_MQTT_ADDR": "", "AIRIM_MQ_ADDR": "", "AIRIM_DATABASE_ADDR": "",
		"AIRIM_MQTT_TLS_CERT_FILE": "", "AIRIM_MQTT_TLS_KEY_FILE": "", "AIRIM_RPC_DENY_FROM_SERVICE": "",
		"AIRIM_LOG_LEVEL": "warn", "AIRIM_RPC_LOG_REQ_MAX_BYTES": "0", "AIRIM_RPC_LOG_RSP_MAX_BYTES": "0",
	} {
		t.Setenv(key, value)
	}
	start := func(name, id, file string) *os.Process {
		t.Helper()
		cmd := exec.CommandContext(ctx, filepath.Join(bin, name+ext))
		cmd.Env = append(os.Environ(), "AIRIM_SERVICES_FILE="+file, "AIRIM_DATA_DIR="+filepath.Join(dir, id), "AIRIM_NODE_ID="+id)
		logs := new(bytes.Buffer)
		cmd.Stderr, cmd.Stdout = logs, logs
		if err := cmd.Start(); err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() {
			_ = cmd.Process.Kill()
			_ = cmd.Wait()
			if t.Failed() {
				t.Logf("%s: %s", id, logs)
			}
		})
		return cmd.Process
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
	for _, service := range []string{"metakv", "database"} {
		start(service, service, a.file)
	}
	orm := db.NewORM("")
	wait("database", func() bool {
		_, err := orm.Raw(ctx, "CREATE TABLE IF NOT EXISTS mqtt_cluster_test (id INTEGER PRIMARY KEY)")
		return err == nil
	})
	start("mq", "mq", a.file)
	bus := mq.NewClient("")
	wait("MQ", func() bool {
		status, err := bus.GetNodeStatus(ctx, &mqpb.AdminRequest{})
		return err == nil && len(status.Nodes) == 1 && status.Nodes[0].Ready
	})
	startBroker := func(id string, v broker) *os.Process {
		t.Helper()
		p := start("mqtt", id, v.file)
		wait(id, func() bool {
			status, err := mqtt.NewClient(v.addr).GetNodeStatus(ctx, &mqttpb.NodeStatusRequest{})
			return err == nil && status.Ready && status.NodeId == id
		})
		return p
	}
	first := startBroker("mqtt-a", a)
	start("user", "user", a.file)
	const subID = "user.mqtt-presence.v1"
	wait("user presence subscription", func() bool {
		if _, err := bus.GetSubscription(ctx, &mqpb.AdminRequest{SubscriptionId: subID}); err != nil {
			return false
		}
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
	route := func(device string) *userpb.DeviceRoute {
		t.Helper()
		res, err := users.ListDeviceRoutes(ctx, &userpb.DeviceRoutesRequest{UserId: uid})
		if err != nil {
			t.Fatal(err)
		}
		for _, r := range res.Routes {
			if r.DeviceId == device {
				return r
			}
		}
		return nil
	}
	server := &Server{users: users, mqtt: mqtt.NewClient("")}
	send := func(id string, expected ...<-chan string) {
		t.Helper()
		attempt, stop := context.WithTimeout(ctx, 5*time.Second)
		defer stop()
		if err := server.deliver(attempt, model.Outbox{Id: id, EventType: "message.new", UserId: uid, PeerId: 2, MsgId: 11}); err != nil {
			t.Fatalf("publish %s: %v", id, err)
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
	// Freeze user on A while the real connection moves to B. The notification
	// must refresh only the stale device and must not be published back to A.
	_, err = bus.PauseDelivery(ctx, &mqpb.AdminRequest{SubscriptionId: subID, ExpectedVersion: 1, OperationId: "pause-presence", Reason: "exercise delayed routing"})
	if err != nil {
		t.Fatal(err)
	}
	current, newCh := connect(b, phone)
	if route(phone.DeviceId).GetNodeId() != "mqtt-a" {
		t.Fatal("expected a stale A route")
	}
	send("during-move", otherCh, newCh)
	wait("old connection closed", func() bool { return !old.IsConnectionOpen() })
	select {
	case id := <-oldCh:
		t.Fatalf("old connection received %s", id)
	default:
	}
	_, err = bus.ResumeDelivery(ctx, &mqpb.AdminRequest{SubscriptionId: subID, ExpectedVersion: 2, OperationId: "resume-presence", Reason: "finish takeover"})
	if err != nil {
		t.Fatal(err)
	}
	wait("user learns B", func() bool {
		r := route(phone.DeviceId)
		return r.GetNodeId() == "mqtt-b" && r.ConnectionId != initial.ConnectionId && r.PresenceVersion > initial.PresenceVersion
	})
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
	t.Log("A to B takeover, stale projection refresh and split delivery passed")
	if err := first.Kill(); err != nil {
		t.Fatal(err)
	}
	wait("dead node fenced and reaped", func() bool {
		nodes, err := rpc.Discover(ctx, "mqtt")
		return err == nil && len(nodes) == 1 && nodes[0].ID == "mqtt-b" && route(desktop.DeviceId) == nil
	})
	send("survivor", newCh)
	current.Disconnect(100)
	wait("user consumes offline", func() bool { return route(phone.DeviceId) == nil })
	_, lastCh := connect(b, phone)
	wait("user consumes reconnect", func() bool { return route(phone.DeviceId).GetNodeId() == "mqtt-b" })
	if _, err := users.Logout(ctx, &userpb.LogoutRequest{SessionToken: phone.SessionToken}); err != nil {
		t.Fatal(err)
	}
	if route(phone.DeviceId) != nil {
		t.Fatal("logged out device still eligible")
	}
	send("after-logout")
	select {
	case got := <-lastCh:
		t.Fatalf("logged out phone received %s", got)
	case <-time.After(250 * time.Millisecond):
	}
	t.Log("expired A cleaned up, B retained its route and delivered until disconnect")
}
