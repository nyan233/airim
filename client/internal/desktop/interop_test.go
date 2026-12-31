package desktop

import (
	"bytes"
	"context"
	"fmt"
	"image"
	"image/jpeg"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"testing"
	"time"

	"github.com/nyan233/airim/client/pb"
	m "github.com/nyan233/airim/client/pb/message"
	user "github.com/nyan233/airim/client/pb/user"
)

// This is an offline interoperability test. Run after flutter pub get with
// AIRIM_DART set to the absolute path of the SDK's dart executable.
func TestDartDesktopHost(t *testing.T) {
	dart := os.Getenv("AIRIM_DART")
	if dart == "" {
		t.Skip("requires the Dart SDK")
	}
	dir := t.TempDir()
	path := filepath.Join(dir, "legacy.pb")
	t.Setenv("AIRIM_SUPPORT_DIR", dir)
	t.Setenv("AIRIM_STATE", path)
	state := &pb.RuntimeState{GatewayEndpoint: testGateway, DeviceInstanceId: "instance", OwnerId: 7, Session: &user.AuthResponse{Profile: &user.Profile{Id: 7}, SessionToken: "fixture", DeviceId: "test", DeviceKey: "key"}, Conversations: []*pb.ConversationState{{PeerId: 8, Cursor: 1, Messages: []*m.Entry{{MsgId: 1, SenderId: 8, Kind: m.Kind_KIND_TEXT}}}}}
	if err := os.WriteFile(path, encode(state), 0600); err != nil {
		t.Fatal(err)
	}
	var img bytes.Buffer
	if err := jpeg.Encode(&img, image.NewRGBA(image.Rect(0, 0, 16, 16)), nil); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filepath.Join(dir, "preview.jpg"), img.Bytes(), 0600); err != nil {
		t.Fatal(err)
	}
	root, err := runDir()
	if err != nil {
		t.Fatal(err)
	}
	sock := filepath.Join(root, fmt.Sprintf("%016x.sock", nonce()))
	listener, err := net.Listen("unix", sock)
	if err != nil {
		t.Fatal(err)
	}
	defer os.Remove(sock)
	defer listener.Close()
	ctx, cancel := context.WithTimeout(t.Context(), 60*time.Second)
	defer cancel()
	c := &child{scope: scope{1 << 58, 2, 3}, proof: randomKey()}
	h := &host{ctx: ctx, cancel: cancel, epoch: c.host, session: c.session, endpoint: sock, ui: c}
	go func() {
		for {
			conn, err := listener.Accept()
			if err != nil {
				return
			}
			go func() { defer conn.Close(); h.accept(conn) }()
		}
	}()
	data, err := packet(c.frame(pb.DesktopFrame_HELLO, 0, 0, encode(&pb.DesktopHello{Role: pb.DesktopHello_CONTROL, Endpoint: sock, Proof: c.proof})), handshakeLimit)
	if err != nil {
		t.Fatal(err)
	}
	run := func(mode string) {
		t.Helper()
		cmd := exec.CommandContext(ctx, dart, "run", "tool/desktop_host_smoke.dart", mode)
		cmd.Dir = "../../desktop"
		cmd.Stdin = bytes.NewReader(data)
		if out, err := cmd.CombinedOutput(); err != nil {
			t.Fatalf("%s: %v %s", mode, err, out)
		}
	}
	run("attach")
	d := h.current.Swap(nil)
	if d == nil {
		t.Fatal("missing runtime")
	}
	d.close()
	s, err := OpenStore(path, testGateway)
	if err != nil {
		t.Fatal(err)
	}
	q := &pb.StoreRequest{Operation: pb.StoreOperation_STORE_COMMIT, Epoch: s.epoch, OwnerId: 7, BaseRevision: s.rev, TxId: 1, Changes: []*pb.ConversationState{{PeerId: 8, Cursor: 2, Messages: []*m.Entry{{SenderId: 8, MsgId: 2, Kind: m.Kind_KIND_TEXT}}}}}
	r, err := s.exchange(q)
	s.Close()
	if err != nil || r.Conflict {
		t.Fatal(err)
	}
	run("reopen")
}
