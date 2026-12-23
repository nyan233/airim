package main

import (
	"bytes"
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/pem"
	"errors"
	"fmt"
	"math/big"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"testing"
	"time"

	paho "github.com/eclipse/paho.mqtt.golang"
	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

type processOutput struct {
	mu   sync.Mutex
	data []byte
}

func (b *processOutput) Write(p []byte) (int, error) {
	b.mu.Lock()
	defer b.mu.Unlock()
	b.data = append(b.data, p...)
	if len(b.data) > 48<<10 {
		b.data = append([]byte(nil), b.data[len(b.data)-(48<<10):]...)
	}
	return len(p), nil
}
func (b *processOutput) String() string { b.mu.Lock(); defer b.mu.Unlock(); return string(b.data) }

type testProcess struct {
	cmd    *exec.Cmd
	done   chan struct{}
	output processOutput
}

func startProcess(t *testing.T, ctx context.Context, executable string, env []string) *testProcess {
	t.Helper()
	p := &testProcess{cmd: exec.CommandContext(ctx, executable), done: make(chan struct{})}
	p.cmd.Env = env
	p.cmd.Stdout, p.cmd.Stderr = &p.output, &p.output
	if err := p.cmd.Start(); err != nil {
		t.Fatal(err)
	}
	go func() { _ = p.cmd.Wait(); close(p.done) }()
	t.Cleanup(func() { _ = p.cmd.Process.Kill(); <-p.done })
	return p
}
func killProcess(t *testing.T, p *testProcess) {
	t.Helper()
	if err := p.cmd.Process.Kill(); err != nil {
		t.Fatal(err)
	}
	<-p.done
}
func testPort(t *testing.T) int {
	t.Helper()
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer l.Close()
	return l.Addr().(*net.TCPAddr).Port
}
func waitUntil(t *testing.T, what string, check func() bool) {
	t.Helper()
	deadline := time.Now().Add(15 * time.Second)
	for time.Now().Before(deadline) {
		if check() {
			return
		}
		time.Sleep(25 * time.Millisecond)
	}
	t.Fatalf("timed out waiting for %s", what)
}
func processEnv(base []string, values map[string]string) []string {
	out := append([]string(nil), base...)
	for key, value := range values {
		out = append(out, key+"="+value)
	}
	return out
}

func TestProcessDevicesWebsocketPresenceAndRecovery(t *testing.T) {
	if os.Getenv("AIRIM_MQTT_INTEGRATION") != "1" {
		t.Skip("set AIRIM_MQTT_INTEGRATION=1 for full process integration")
	}
	if os.Getenv("AIRIM_SESSION_TEST_VALKEY_ADDR") != "" {
		configureTestValkey(t)
	}
	dbtest.Isolate(t)
	ctx, cancel := context.WithTimeout(context.Background(), 150*time.Second)
	defer cancel()
	dir := t.TempDir()
	bin := filepath.Join(dir, "bin")
	if err := os.Mkdir(bin, 0700); err != nil {
		t.Fatal(err)
	}
	root, _ := filepath.Abs(filepath.Join("..", ".."))
	build := exec.CommandContext(ctx, "go", "build", "-buildvcs=false", "-o", bin+string(os.PathSeparator), "./service/metakv", "./service/mqtt")
	build.Dir = root
	if data, err := build.CombinedOutput(); err != nil {
		t.Fatalf("build: %v %s", err, data)
	}
	ext := ""
	if runtime.GOOS == "windows" {
		ext = ".exe"
	}
	ports := map[string]int{}
	var registry []rpc.Service
	wsPort := testPort(t)
	for _, name := range []string{"metakv", "mqtt"} {
		ports[name] = testPort(t)
		entry := rpc.Service{Service: name, Ports: []rpc.ServicePort{{Kind: "rpc", Port: ports[name]}}}
		if name == "mqtt" {
			entry.Ports = append(entry.Ports, rpc.ServicePort{Kind: "mqtt_ws", Port: wsPort})
		}
		registry = append(registry, entry)
	}
	data, _ := jjs.Marshal(registry)
	registryPath := filepath.Join(dir, "services.json")
	if err := os.WriteFile(registryPath, data, 0600); err != nil {
		t.Fatal(err)
	}
	for key, value := range map[string]string{"AIRIM_SERVICES_FILE": registryPath, "AIRIM_METAKV_HOST": "127.0.0.1", "AIRIM_MQTT_HOST": "127.0.0.1", "AIRIM_BIND_HOST": "127.0.0.1", "AIRIM_ADVERTISE_HOST": "127.0.0.1", "AIRIM_RPC_DENY_FROM_SERVICE": "", "AIRIM_LOG_LEVEL": "warn", "AIRIM_RPC_LOG_REQ_MAX_BYTES": "0", "AIRIM_RPC_LOG_RSP_MAX_BYTES": "0"} {
		t.Setenv(key, value)
	}
	base := os.Environ()
	processes := map[string]*testProcess{}
	defer func() {
		if t.Failed() {
			for name, p := range processes {
				t.Logf("%s:\n%s", name, p.output.String())
			}
		}
	}()
	start := func(name string, extra map[string]string) *testProcess {
		env := map[string]string{"AIRIM_DATA_DIR": filepath.Join(dir, name), "AIRIM_NODE_ID": name + "-test"}
		for k, v := range extra {
			env[k] = v
		}
		p := startProcess(t, ctx, filepath.Join(bin, name+ext), processEnv(base, env))
		processes[name] = p
		return p
	}
	start("metakv", nil)
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	mqttProcess := start("mqtt", nil)
	client := mqttclient.NewClient("")
	waitReady := func() {
		t.Helper()
		waitUntil(t, "MQTT readiness", func() bool {
			select {
			case <-mqttProcess.done:
				t.Fatalf("MQTT exited:\n%s", mqttProcess.output.String())
			default:
			}
			poll, stop := context.WithTimeout(ctx, time.Second)
			defer stop()
			res, err := client.GetNodeStatus(poll, &pb.NodeStatusRequest{})
			return err == nil && res.Ready
		})
	}
	waitReady()
	management := rpc.WithHeaders(ctx, rpc.Headers{FromService: "user", ReqID: "mqtt-management-test", CallID: 123})
	register := func(id string) *pb.RegisterResponse {
		t.Helper()
		res, err := client.Register(management, &pb.RegisterRequest{UserId: 7, RegistrationId: id})
		if err != nil {
			t.Fatal(err)
		}
		return res
	}
	a, b := register("phone"), register("desktop")
	again := register("phone")
	if a.Device.DeviceId != again.Device.DeviceId || a.DeviceKey != again.DeviceKey || a.Device.DeviceId == b.Device.DeviceId {
		t.Fatal("registration idempotency/device isolation failed")
	}
	url := fmt.Sprintf("ws://127.0.0.1:%d/mqtt", wsPort)
	connect := func(device *pb.RegisterResponse, password, id string, secure *tls.Config, success bool) paho.Client {
		t.Helper()
		opts := paho.NewClientOptions().AddBroker(url).SetClientID(id).SetUsername(device.Device.DeviceId).SetPassword(password).SetCleanSession(true).SetKeepAlive(10 * time.Second).SetAutoReconnect(false).SetConnectTimeout(2 * time.Second)
		if secure != nil {
			opts.SetTLSConfig(secure)
		}
		c := paho.NewClient(opts)
		token := c.Connect()
		if !token.WaitTimeout(4 * time.Second) {
			t.Fatal("MQTT connect timed out")
		}
		if success && token.Error() != nil {
			t.Fatal("connect:", token.Error())
		}
		if !success && token.Error() == nil {
			c.Disconnect(0)
			t.Fatal("invalid MQTT credentials accepted")
		}
		t.Cleanup(func() { c.Disconnect(0) })
		return c
	}
	password := func(device *pb.RegisterResponse) string {
		t.Helper()
		p, err := mqttclient.NewConnectPassword(device.Device.DeviceId, device.DeviceKey, time.Now())
		if err != nil {
			t.Fatal(err)
		}
		return p
	}
	online := func(device *pb.RegisterResponse, want bool) *pb.Device {
		t.Helper()
		var found *pb.Device
		waitUntil(t, "device presence", func() bool {
			res, err := client.ListDevices(ctx, &pb.ListDevicesRequest{UserId: 7})
			if err != nil {
				return false
			}
			for _, d := range res.Devices {
				if d.DeviceId == device.Device.DeviceId {
					found = d
					return d.Online == want
				}
			}
			return false
		})
		return found
	}
	checkMQTT5Connection(t, url, a, password(a))
	online(a, false)
	// Missing device, wrong key, stale timestamp, spoofed client ID, nonce replay.
	unknown := proto.Clone(a).(*pb.RegisterResponse)
	unknown.Device.DeviceId = "d_00000000000000000000000000000000"
	connect(unknown, password(unknown), unknown.Device.DeviceId, nil, false)
	stale, _ := mqttclient.NewConnectPassword(a.Device.DeviceId, a.DeviceKey, time.Now().Add(-time.Hour))
	connect(a, stale, a.Device.DeviceId, nil, false)
	connect(a, password(a), b.Device.DeviceId, nil, false)
	// Two concurrent submissions of one fresh credential may accept only one.
	concurrentDevice := register("concurrent-connect")
	sharedPassword := password(concurrentDevice)
	// A bad signature must not consume the nonce before the real device connects.
	var wrong mqttclient.ConnectCredentials
	if err := jjs.Unmarshal([]byte(sharedPassword), &wrong); err != nil {
		t.Fatal(err)
	}
	wrong.Signature, err = mqttclient.SignConnect(concurrentDevice.Device.DeviceId, b.DeviceKey, wrong.Nonce, wrong.Timestamp)
	if err != nil {
		t.Fatal(err)
	}
	invalid, err := jjs.Marshal(wrong)
	if err != nil {
		t.Fatal(err)
	}
	connect(concurrentDevice, string(invalid), concurrentDevice.Device.DeviceId, nil, false)
	var attempts [2]paho.Client
	accepted := make(chan bool, 2)
	for i := range attempts {
		attempts[i] = paho.NewClient(paho.NewClientOptions().AddBroker(url).SetClientID(concurrentDevice.Device.DeviceId).SetUsername(concurrentDevice.Device.DeviceId).SetPassword(sharedPassword).SetCleanSession(true).SetKeepAlive(10 * time.Second).SetAutoReconnect(false).SetConnectTimeout(2 * time.Second))
		go func(c paho.Client) {
			token := c.Connect()
			accepted <- token.WaitTimeout(4*time.Second) && token.Error() == nil
		}(attempts[i])
	}
	successes := 0
	for range attempts {
		if <-accepted {
			successes++
		}
	}
	if successes != 1 {
		t.Fatalf("concurrent replay accepted %d times", successes)
	}
	online(concurrentDevice, true)
	for _, attempt := range attempts {
		attempt.Disconnect(50)
	}
	online(concurrentDevice, false)
	firstPassword := password(a)
	phone := connect(a, firstPassword, a.Device.DeviceId, nil, true)
	first := online(a, true)
	connect(a, firstPassword, a.Device.DeviceId, nil, false)
	desktop := connect(b, password(b), b.Device.DeviceId, nil, true)
	online(b, true)
	receivedA, receivedB := make(chan []byte, 4), make(chan []byte, 4)
	subscribe := func(c paho.Client, topic string, ch chan []byte, success bool) {
		t.Helper()
		token := c.Subscribe(topic, 1, func(_ paho.Client, m paho.Message) { ch <- append([]byte(nil), m.Payload()...) })
		if !token.WaitTimeout(3 * time.Second) {
			t.Fatal("subscribe timeout")
		}
		code, exists := token.(*paho.SubscribeToken).Result()[topic]
		granted := token.Error() == nil && exists && code < 0x80
		if success && !granted {
			t.Fatal(token.Error())
		}
		if !success && granted {
			t.Fatal("forbidden subscription accepted")
		}
	}
	subscribe(phone, b.Topic, receivedA, false)
	subscribe(phone, "airim/#", receivedA, false)
	subscribe(phone, a.Topic, receivedA, true)
	subscribe(desktop, b.Topic, receivedB, true)
	publish := func() {
		t.Helper()
		res, err := client.Publish(management, &pb.PublishRequest{UserId: 7, DeviceIds: []string{a.Device.DeviceId, b.Device.DeviceId}, Notification: &pb.Notification{EventId: "notification-1", EventType: "NEW_MESSAGE", SchemaVersion: 1, Payload: []byte("pull-updates")}})
		if err != nil {
			t.Fatal(err)
		}
		for _, r := range res.Results {
			if r.Status.Code != rpcerror.Success {
				t.Fatalf("publish %s: %v", r.DeviceId, r.Status)
			}
		}
	}
	publish()
	for _, ch := range []chan []byte{receivedA, receivedB} {
		select {
		case data := <-ch:
			n := new(pb.Notification)
			if err := proto.Unmarshal(data, n); err != nil || n.EventId != "notification-1" {
				t.Fatal("notification envelope", err)
			}
		case <-time.After(3 * time.Second):
			t.Fatal("device notification missing")
		}
	}
	// A client publish must not reach another device's subscribed topic.
	forbidden := desktop.Publish(a.Topic, 0, false, []byte("forbidden"))
	_ = forbidden.WaitTimeout(time.Second)
	deadline := time.NewTimer(200 * time.Millisecond)
checkForbidden:
	for {
		select {
		case data := <-receivedA:
			if bytes.Equal(data, []byte("forbidden")) {
				t.Fatal("client publish bypassed outbound-only ACL")
			}
			// A rejected wildcard can still remain in Paho's local routing table,
			// producing duplicate callbacks for a legitimate QoS notification.
			n := new(pb.Notification)
			if err := proto.Unmarshal(data, n); err != nil || n.EventId != "notification-1" {
				t.Fatal("unexpected notification during ACL check", err)
			}
		case <-deadline.C:
			break checkForbidden
		}
	}
	deadline.Stop()
	if !desktop.IsConnectionOpen() {
		desktop = connect(b, password(b), b.Device.DeviceId, nil, true)
		online(b, true)
	}
	// Same-device takeover must keep the new generation online.
	replacementPassword := password(a)
	replacement := connect(a, replacementPassword, a.Device.DeviceId, nil, true)
	current := online(a, true)
	waitUntil(t, "connection generation replacement", func() bool { current = online(a, true); return current.ConnectionId != first.ConnectionId })
	time.Sleep(100 * time.Millisecond)
	if after := online(a, true); after.ConnectionId != current.ConnectionId {
		t.Fatal("old callback overwrote replacement")
	}
	if _, err := client.DisconnectDevice(management, &pb.DeviceRequest{UserId: 7, DeviceId: a.Device.DeviceId, ConnectionId: first.ConnectionId}); err == nil {
		t.Fatal("stale generation disconnected current device")
	}
	if _, err := client.Unregister(management, &pb.DeviceRequest{UserId: 8, DeviceId: a.Device.DeviceId}); err == nil {
		t.Fatal("another user unregistered device")
	}
	if _, err := client.Unregister(management, &pb.DeviceRequest{UserId: 7, DeviceId: a.Device.DeviceId}); err != nil {
		t.Fatal(err)
	}
	if _, err := client.Unregister(management, &pb.DeviceRequest{UserId: 7, DeviceId: a.Device.DeviceId}); err != nil {
		t.Fatal("repeated unregister", err)
	}
	online(a, false)
	connect(a, password(a), a.Device.DeviceId, nil, false)
	var remote *rpc.RemoteError
	if _, err := client.Register(management, &pb.RegisterRequest{UserId: 7, RegistrationId: "phone"}); !errors.As(err, &remote) || remote.Code != int32(pb.ErrorCode_MQTT_DEVICE_INACTIVE) {
		t.Fatal("old registration resurrected credential", err)
	}
	// Revocation disconnects and rejects subsequent reconnects.
	if _, err := client.RevokeDevice(management, &pb.DeviceRequest{UserId: 7, DeviceId: b.Device.DeviceId}); err != nil {
		t.Fatal(err)
	}
	online(b, false)
	connect(b, password(b), b.Device.DeviceId, nil, false)
	// A publish identifies a stale generation without changing its stored route.
	// The caller can now conditionally retire just that generation.
	d := register("restart-device")
	restartPassword := password(d)
	restartClient := connect(d, restartPassword, d.Device.DeviceId, nil, true)
	beforeRestart := online(d, true)
	killProcess(t, mqttProcess)
	mqttProcess = start("mqtt", nil)
	waitReady()
	deadRoute := online(d, true)
	if deadRoute.ConnectionId != beforeRestart.ConnectionId {
		t.Fatal("unexpected connection generation")
	}
	result, err := client.Publish(management, &pb.PublishRequest{UserId: 7, Targets: []*pb.PublishTarget{{DeviceId: deadRoute.DeviceId, ConnectionId: deadRoute.ConnectionId}}, Notification: &pb.Notification{EventId: "repair", EventType: "test", SchemaVersion: 1}})
	if err != nil || len(result.GetResults()) != 1 || result.Results[0].Status.Code != int32(pb.ErrorCode_MQTT_VERSION_CONFLICT) {
		t.Fatalf("expected stale route: %v %v", result, err)
	}
	if online(d, true).ConnectionId != deadRoute.ConnectionId {
		t.Fatal("Publish changed routing state")
	}
	if _, err := client.DisconnectDevice(management, &pb.DeviceRequest{UserId: 7, DeviceId: deadRoute.DeviceId, ConnectionId: deadRoute.ConnectionId}); err != nil {
		t.Fatal(err)
	}
	afterRestart := online(d, false)
	if afterRestart.PresenceVersion <= beforeRestart.PresenceVersion {
		t.Fatal("conditional cleanup did not repair stale presence")
	}
	connect(d, restartPassword, d.Device.DeviceId, nil, false)
	restartClient = connect(d, password(d), d.Device.DeviceId, nil, true)
	online(d, true)
	// Persisted credentials and actual TLS certificate validation over WSS.
	killProcess(t, mqttProcess)
	cert, key, roots := testCertificate(t, dir)
	mqttProcess = start("mqtt", map[string]string{"AIRIM_MQTT_TLS_CERT_FILE": cert, "AIRIM_MQTT_TLS_KEY_FILE": key})
	waitReady()
	url = fmt.Sprintf("wss://127.0.0.1:%d/mqtt", wsPort)
	connect(d, password(d), d.Device.DeviceId, &tls.Config{MinVersion: tls.VersionTLS12}, false)
	connect(d, password(d), d.Device.DeviceId, &tls.Config{MinVersion: tls.VersionTLS12, RootCAs: roots, ServerName: "wrong-host"}, false)
	secureClient := connect(d, password(d), d.Device.DeviceId, &tls.Config{MinVersion: tls.VersionTLS12, RootCAs: roots}, true)
	online(d, true)
	secureClient.Disconnect(50)
	online(d, false)
	// The common perm plugin always blocks gateway, including empty env policy.
	_, err = client.GetNodeStatus(rpc.WithHeaders(ctx, rpc.Headers{FromService: "gateway"}), &pb.NodeStatusRequest{})
	if err == nil || !strings.Contains(err.Error(), "not allowed") {
		t.Fatal("gateway reached MQTT", err)
	}
	// Also exercise normal cancellation/shutdown; Windows Kill bypasses it.
	killProcess(t, mqttProcess)
	t.Setenv("AIRIM_NODE_ID", "mqtt-graceful-test")
	t.Setenv("AIRIM_MQTT_TLS_CERT_FILE", "")
	t.Setenv("AIRIM_MQTT_TLS_KEY_FILE", "")
	gracefulCtx, stopGraceful := context.WithCancel(ctx)
	gracefulDone := make(chan error, 1)
	go func() { gracefulDone <- run(gracefulCtx) }()
	defer stopGraceful()
	waitUntil(t, "graceful node readiness", func() bool {
		select {
		case err := <-gracefulDone:
			t.Fatalf("MQTT stopped during startup: %v", err)
		default:
		}
		res, err := client.GetNodeStatus(ctx, &pb.NodeStatusRequest{})
		return err == nil && res.Ready && res.NodeId == "mqtt-graceful-test"
	})
	url = fmt.Sprintf("ws://127.0.0.1:%d/mqtt", wsPort)
	survivor := connect(d, password(d), d.Device.DeviceId, nil, true)
	online(d, true)

	// Losing a single offline write must not stop unrelated live sockets.
	other := register("lost-disconnect")
	leaving := connect(other, password(other), other.Device.DeviceId, nil, true)
	route := online(other, true)
	if _, err := orm.Raw(ctx, "ALTER TABLE mqtt_devices RENAME TO unavailable_devices"); err != nil {
		t.Fatal(err)
	}
	leaving.Disconnect(50)
	waitUntil(t, "surviving connection during database outage", func() bool {
		select {
		case err := <-gracefulDone:
			t.Fatalf("disconnect stopped broker: %v", err)
		default:
		}
		status, err := client.GetNodeStatus(ctx, &pb.NodeStatusRequest{})
		return err == nil && status.Ready && status.OnlineDevices == 1 && survivor.IsConnected()
	})
	if _, err := orm.Raw(ctx, "ALTER TABLE unavailable_devices RENAME TO mqtt_devices"); err != nil {
		t.Fatal(err)
	}
	waitUntil(t, "stale route after database recovery", func() bool {
		row, err := deviceByID(ctx, orm, route.DeviceId)
		return err == nil && row.Online && row.ConnectionId == route.ConnectionId
	})
	result, err = client.Publish(management, &pb.PublishRequest{
		UserId: 7, Targets: []*pb.PublishTarget{{DeviceId: route.DeviceId, ConnectionId: route.ConnectionId}},
		Notification: &pb.Notification{EventId: "repair-disconnect", EventType: "test", SchemaVersion: 1},
	})
	if err != nil || len(result.GetResults()) != 1 || result.Results[0].Status.Code != int32(pb.ErrorCode_MQTT_VERSION_CONFLICT) {
		t.Fatalf("expected disconnected target after recovery: %v %v", result, err)
	}
	if _, err := client.DisconnectDevice(management, &pb.DeviceRequest{UserId: 7, DeviceId: route.DeviceId, ConnectionId: route.ConnectionId}); err != nil {
		t.Fatal(err)
	}
	online(other, false)
	online(d, true)
	stopGraceful()
	select {
	case err := <-gracefulDone:
		if err != nil {
			t.Fatal("graceful shutdown", err)
		}
	case <-time.After(20 * time.Second):
		t.Fatal("graceful shutdown did not finish")
	}
	afterShutdown, err := deviceByID(ctx, orm, d.Device.DeviceId)
	if err != nil || afterShutdown.Online {
		t.Fatalf("graceful shutdown left device online: %v", err)
	}
	_ = phone
	_ = replacement
	_ = restartClient
}

func testCertificate(t *testing.T, dir string) (string, string, *x509.CertPool) {
	t.Helper()
	public, private, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	template := &x509.Certificate{SerialNumber: big.NewInt(1), Subject: pkix.Name{CommonName: "mqtt-test"}, NotBefore: time.Now().Add(-time.Minute), NotAfter: time.Now().Add(time.Hour), IPAddresses: []net.IP{net.ParseIP("127.0.0.1")}, KeyUsage: x509.KeyUsageDigitalSignature | x509.KeyUsageCertSign, ExtKeyUsage: []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth}, IsCA: true, BasicConstraintsValid: true}
	der, err := x509.CreateCertificate(rand.Reader, template, template, public, private)
	if err != nil {
		t.Fatal(err)
	}
	certPEM := pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: der})
	keyDER, _ := x509.MarshalPKCS8PrivateKey(private)
	cert, key := filepath.Join(dir, "mqtt-cert.pem"), filepath.Join(dir, "mqtt-key.pem")
	if err = os.WriteFile(cert, certPEM, 0600); err != nil {
		t.Fatal(err)
	}
	if err = os.WriteFile(key, pem.EncodeToMemory(&pem.Block{Type: "PRIVATE KEY", Bytes: keyDER}), 0600); err != nil {
		t.Fatal(err)
	}
	roots := x509.NewCertPool()
	roots.AppendCertsFromPEM(certPEM)
	return cert, key, roots
}
