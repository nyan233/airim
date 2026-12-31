//go:build integration

package call

import (
	"context"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/http/httputil"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"time"

	lk "github.com/livekit/protocol/livekit"
	"github.com/nyan233/airim/service/call/client/pb"
	"google.golang.org/protobuf/encoding/protojson"
)

// Use real LiveKit signalling, ICE, SRTP and two separate Chromium profiles.
// Only identity, group membership and the outer IM gateway are fixtures.
// Never run against an existing installation or an externally reachable node.
func TestLiveKitBrowser(t *testing.T) {
	bin := os.Getenv("AIRIM_TEST_LIVEKIT")
	if bin == "" {
		t.Skip("set AIRIM_TEST_LIVEKIT to a local livekit-server binary")
	}
	s, _, _ := voiceFixture(t)
	s.now = time.Now
	ctx, cancel := context.WithTimeout(t.Context(), 105*time.Second)
	defer cancel()
	port := func() int {
		l, err := net.Listen("tcp", "127.0.0.1:0")
		if err != nil {
			t.Fatal(err)
		}
		defer l.Close()
		return l.Addr().(*net.TCPAddr).Port
	}
	lkPort, webPort := port(), port()
	origin := fmt.Sprintf("http://127.0.0.1:%d", lkPort)
	web := fmt.Sprintf("http://127.0.0.1:%d", webPort)
	config := fmt.Sprintf(`port: %d
bind_addresses: [127.0.0.1]
rtc:
  node_ip: 127.0.0.1
  tcp_port: 0
  udp_port: 42810-42825
  enable_loopback_candidate: true
  ips:
    includes: [127.0.0.1/32]
  stun_servers: [127.0.0.1:1]
room:
  auto_create: false
  max_participants: 50
token_revocation:
  enabled: true
  ttl: 15m
keys:
  %s: %s
logging:
  level: warn
`, lkPort, s.voice.key, s.voice.secret)
	proc := exec.CommandContext(ctx, bin)
	proc.Env = append(os.Environ(), "LIVEKIT_CONFIG="+config)
	if err := proc.Start(); err != nil {
		t.Fatal(err)
	}
	defer func() { proc.Process.Kill(); proc.Wait() }()
	for i := 0; ; i++ {
		if i > 80 {
			t.Fatal("local SFU failed to start")
		}
		if res, err := http.Get(origin); err == nil {
			res.Body.Close()
			break
		}
		time.Sleep(100 * time.Millisecond)
	}
	s.voice.api = lk.NewRoomServiceProtobufClient(origin, &http.Client{Timeout: 3 * time.Second})
	addr, _ := url.Parse(origin)
	proxy := httptest.NewTLSServer(s.voiceHandler(httputil.NewSingleHostReverseProxy(addr), []string{web}))
	defer proxy.Close()
	s.voice.public = "wss" + strings.TrimPrefix(proxy.URL, "https")
	type action func(context.Context, *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error)
	routes := map[string]action{
		"StartGroupVoice": s.StartGroupVoice, "JoinGroupVoice": s.JoinGroupVoice, "GetGroupVoice": s.GetGroupVoice,
		"SyncGroupVoice": s.SyncGroupVoice, "SetGroupVoiceMic": s.SetGroupVoiceMic, "LeaveGroupVoice": s.LeaveGroupVoice,
		"EndGroupVoice": s.EndGroupVoice,
	}
	bridge := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		fn := routes[filepath.Base(r.URL.Path)]
		req := new(pb.GroupVoiceRequest)
		data, err := io.ReadAll(io.LimitReader(r.Body, 4096))
		if r.Method != "POST" || fn == nil || err != nil || protojson.Unmarshal(data, req) != nil || req.GroupId != testGroup {
			w.WriteHeader(400)
			return
		}
		actor := caller
		if r.Header.Get("Test-Actor") == "2" {
			actor = phone
		}
		result, err := fn(actor, req)
		if err != nil {
			t.Logf("call fixture failed at %s (%T)", filepath.Base(r.URL.Path), err)
			w.WriteHeader(409)
			return
		}
		b, _ := protojson.MarshalOptions{UseProtoNames: true}.Marshal(result)
		w.Header().Set("Content-Type", "application/json")
		w.Write(b)
	}))
	defer bridge.Close()
	done := make(chan struct{})
	go func() { defer close(done); s.runVoice(ctx) }()
	defer func() { cancel(); <-done }()
	cmd := exec.CommandContext(ctx, "node", "node_modules/@playwright/test/cli.js", "test", "group-voice.spec.ts", "--grep", "LiveKit", "--workers=1")
	cmd.Dir = "../../client/web"
	cmd.Env = append(os.Environ(), "AIRIM_TEST_VOICE_BRIDGE="+bridge.URL, fmt.Sprintf("AIRIM_WEB_TEST_PORT=%d", webPort))
	data, err := cmd.CombinedOutput()
	if err != nil {
		t.Fatalf("browser: %v\n%s", err, data)
	}
	t.Log(string(data))
}
