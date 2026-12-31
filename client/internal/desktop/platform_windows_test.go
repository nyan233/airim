package desktop

import (
	"context"
	"net"
	"os"
	"path/filepath"
	"runtime"
	"testing"
	"time"
	"unsafe"

	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
	user "github.com/nyan233/airim/client/pb/user"
	"golang.org/x/sys/windows"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
)

// Run an isolated test binary beside airim_shell.dll. Only the RPC boundary
// is simulated. The real Call renderer must reach READY. The other device
// wins the accept race so no capture permissions or devices are touched.
func TestWindowsBackgroundWake(t *testing.T) {
	exe := os.Getenv("AIRIM_TEST_RENDERER")
	if exe == "" {
		t.Skip("requires a local release bundle and interactive Windows session")
	}
	dir := t.TempDir()
	t.Setenv("AIRIM_SUPPORT_DIR", dir)
	t.Setenv("AIRIM_STATE", filepath.Join(dir, "synthetic.pb"))
	endpoint, err := runDir()
	if err != nil {
		t.Fatal(err)
	}
	path := filepath.Join(endpoint, "test.sock")
	listener, err := net.Listen("unix", path)
	if err != nil {
		t.Fatal(err)
	}
	defer os.Remove(path)
	defer listener.Close()
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	h := &host{ctx: ctx, cancel: cancel, epoch: 1, session: 2, endpoint: path, executable: exe}
	d := &device{ctx: ctx, support: dir, store: testStore(t)}
	h.current.Store(d)
	c := newCalls(h, d)
	d.calls = c
	d.alerts = newAlerts(h, d)
	profile, err := anypb.New(&user.ProfileResponse{Profile: &user.Profile{Id: 8, Name: "测试联系人"}})
	if err != nil {
		t.Fatal(err)
	}
	d.names.observe(7, "test", profile)
	go func() {
		for {
			conn, e := listener.Accept()
			if e != nil {
				return
			}
			go func() { defer conn.Close(); h.accept(conn) }()
		}
	}()
	done := make(chan struct{})
	actions := make(chan int, 8)
	go func() {
		h.shell.run(func(which int, ref string) { actions <- which; h.action(which, ref) })
		close(done)
	}()
	<-h.shell.started()
	if !h.shell.available() {
		t.Fatal("tray not installed")
	}
	defer func() { h.shell.quit(); <-done }()
	t.Run("toast", func(t *testing.T) {
		commitNotice(t, d)
		a := d.alerts
		a.prefs = func(*pb.StoreChat) bool { return true }
		a.notify = h.shell.message
		a.present(&pb.RuntimeEvent{Kind: pb.EventKind_REALTIME_NOTICE, PeerId: 8, MessageId: 1})
		defer a.clear()
		if len(a.shown) != 1 {
			t.Fatalf("toast not submitted, permitted=%v", h.shell.permitted())
		}
		for ref := range a.shown {
			waitUntil(t, func() bool {
				return h.shell.display(7, ref, presentation{title: "测试联系人", body: "本机测试 <AirIM> & 你好"}, 0, 0)
			})
			if _, err := d.store.db.Exec("UPDATE message_row SET unread=0"); err != nil {
				t.Fatal(err)
			}
			a.reconcile(false)
			waitUntil(t, func() bool { return !h.shell.post(7, ref, "") })
		}
	})
	ui := windows.NewLazySystemDLL("user32.dll")
	find := ui.NewProc("FindWindowW")
	send := ui.NewProc("SendMessageW")
	card := func() uintptr {
		cls, _ := windows.UTF16PtrFromString("AirIM.CallPopup")
		hwnd, _, _ := find.Call(uintptr(unsafe.Pointer(cls)), 0)
		if hwnd == 0 {
			return 0
		}
		var pid uint32
		ui.NewProc("GetWindowThreadProcessId").Call(hwnd, uintptr(unsafe.Pointer(&pid)))
		visible, _, _ := ui.NewProc("IsWindowVisible").Call(hwnd)
		if pid != uint32(os.Getpid()) || visible == 0 {
			return 0
		}
		return hwnd
	}
	v := ringing()
	ack := make(chan bool, 4)
	accepted := make(chan bool, 2)
	invited := make(chan bool, 1)
	polled := make(chan bool, 1)
	c.rpc = func(_ context.Context, method string, q proto.Message) (*call.CallResponse, error) {
		r := &call.CallResponse{Update: &call.Update{Call: proto.CloneOf(v)}}
		switch method {
		case "Sync":
			if q.(*call.SyncRequest).Ringing {
				ack <- card() != 0
			} else if v.CallerId == 7 {
				select {
				case polled <- !q.(*call.SyncRequest).Connected:
				default:
				}
			}
		case "Invite":
			req := q.(*call.InviteRequest)
			invited <- req.PeerId == 8 && req.RequestId != ""
		case "Accept":
			accepted <- true
			r.Update.AnsweredElsewhere = true
			r.Update.Call.Phase = call.Phase_CONNECTING
		default:
			t.Errorf("unexpected control %s", method)
		}
		return r, nil
	}
	start := time.Now()
	c.mu.Lock()
	c.event(invite(v))
	c.mu.Unlock()
	if card() == 0 {
		t.Fatal("native call alert missing")
	}
	if !<-ack {
		t.Fatal("ack before alert")
	}
	t.Logf("invitation to native card and ringing ack %v", time.Since(start))
	saveTestCard(t, card(), "incoming")
	v.Phase = call.Phase_ENDED
	v.Reason = call.Reason_CANCELLED
	c.mu.Lock()
	c.event(invite(v))
	c.mu.Unlock()
	saveTestCard(t, card(), "cancelled")
	waitUntil(t, func() bool { return card() == 0 })
	if h.ui != nil || h.call != nil {
		t.Fatal("cancellation leaked a window")
	}
	v = ringing()
	v.CallId = "abcdef0123456789abcdef0123456789"
	v.Video = true
	if err := os.WriteFile(filepath.Join(dir, "theme.txt"), []byte("dark"), 0600); err != nil {
		t.Fatal(err)
	}
	c.mu.Lock()
	c.event(invite(v))
	c.mu.Unlock()
	if card() == 0 || !<-ack {
		t.Fatal("second alert missing")
	}
	saveTestCard(t, card(), "video")
	dpi, _, _ := ui.NewProc("GetDpiForWindow").Call(card())
	xy := (138*dpi/96)<<16 | 270*dpi/96
	runtime.LockOSThread()
	dpiContext := ui.NewProc("SetThreadDpiAwarenessContext")
	before, _, _ := dpiContext.Call(^uintptr(3))
	w := card()
	send.Call(w, 0x200, 0, xy)
	saveTestCard(t, w, "hover")
	start = time.Now()
	send.Call(w, 0x201, 1, xy)
	send.Call(w, 0x202, 0, xy)
	dpiContext.Call(before)
	runtime.UnlockOSThread()
	select {
	case action := <-actions:
		if action != 3 {
			t.Fatalf("wrong action %d", action)
		}
	case <-time.After(2 * time.Second):
		t.Fatalf("no answer click, DPI=%d", dpi)
	}
	select {
	case <-accepted:
		t.Logf("answer to CallReady and revalidation %v", time.Since(start))
	case <-time.After(12 * time.Second):
		h.mu.Lock()
		started := h.call != nil
		ready := started && h.call.control != nil
		h.mu.Unlock()
		t.Fatalf("no authorized call renderer: running=%v handshake=%v", started, ready)
	}
	waitUntil(t, func() bool { h.mu.Lock(); defer h.mu.Unlock(); return h.call == nil })
	waitUntil(t, func() bool { return card() == 0 })
	c.mu.Lock()
	if c.granted || h.ui != nil || card() != 0 {
		c.mu.Unlock()
		t.Fatal("other device won, host retained local presentation")
	}
	// Exercise the other direction without allowing the simulated peer to
	// answer. A ringing caller may poll, never claim connected media.
	v = ringing()
	v.CallId = "0123456789abcdef0123456789abcdef"
	v.CallerId, v.CalleeId = 7, 8
	c.mu.Unlock()
	if _, err := c.command(ctx, &connection{role: pb.DesktopHello_CONTROL}, &pb.DesktopCall{Action: pb.DesktopCall_DIAL, Peer: 8}); err != nil {
		t.Fatal(err)
	}
	select {
	case valid := <-invited:
		if !valid {
			t.Fatal("unbound invite")
		}
	case <-time.After(10 * time.Second):
		t.Fatal("caller never ready")
	}
	select {
	case ok := <-polled:
		if !ok {
			t.Fatal("premature media heartbeat")
		}
	case <-time.After(7 * time.Second):
		t.Fatal("no scoped call sync")
	}
	c.mu.Lock()
	v.Phase = call.Phase_ENDED
	c.event(invite(v))
	c.mu.Unlock()
	waitUntil(t, func() bool { h.mu.Lock(); defer h.mu.Unlock(); return h.call == nil })
}
func waitUntil(t *testing.T, ok func() bool) {
	t.Helper()
	for i := 0; i < 160; i++ {
		if ok() {
			return
		}
		time.Sleep(50 * time.Millisecond)
	}
	t.Fatal("native state timeout")
}
