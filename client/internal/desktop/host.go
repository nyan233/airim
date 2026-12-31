package desktop

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"errors"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"runtime/debug"
	"sync"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/client/internal/binding"
	"github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

type child struct {
	scope
	cmd                      *exec.Cmd
	proof, dataProof         []byte
	control, data            *connection
	ready, detaching, reopen bool
	pending                  *pb.DesktopWindow
}
type host struct {
	ctx                  context.Context
	cancel               context.CancelFunc
	mu                   sync.Mutex
	ui, call             *child
	endpoint, executable string
	epoch, session       uint64
	// Never hold the process mutex across a database, socket or network call.
	attachMu   sync.Mutex
	current    atomic.Pointer[device]
	foreground atomic.Int64
	shell      platform
}
type device struct {
	ctx           context.Context
	cancel        context.CancelFunc
	client        *binding.Client
	store         *Store
	path, support string
	// Latest MQTT lifecycle state, replayed when a renderer attaches after it.
	online atomic.Bool
	calls  *calls
	alerts *alerts
	media  media
	names  directory
	// Last location is memory-only, keyed to this device. No message bodies.
	location       *pb.StoreChat
	locationOwner  int64
	locationDevice string
}

func (d *device) close() {
	if d == nil {
		return
	}
	d.calls.close()
	d.cancel()
	d.client.Close()
	d.alerts.clear()
	d.media.close()
	d.store.Close()
}

func randomKey() []byte { v := make([]byte, 32); rand.Read(v); return v }
func runDir() (string, error) {
	root, err := privateRoot()
	if err != nil {
		return "", err
	}
	support := os.Getenv("AIRIM_SUPPORT_DIR")
	if support != "" {
		support, err = filepath.Abs(support)
		if err != nil {
			return "", err
		}
	}
	name := fmt.Sprintf("aim-%x", sha256.Sum256([]byte(support)))[:16]
	dir := filepath.Join(root, name)
	if err = os.MkdirAll(dir, 0700); err != nil {
		return "", err
	}
	if err = protectDir(dir); err != nil {
		return "", err
	}
	if len(filepath.Join(dir, "0000000000000000.sock")) > 100 {
		return "", errors.New("desktop UDS path exceeds 100 bytes")
	}
	return dir, nil
}

func Run(executable string) error {
	debug.SetMemoryLimit(32 << 20)
	dir, err := runDir()
	if err != nil {
		return err
	}
	discovery := filepath.Join(dir, "endpoint")
	lock, err := exclusive(filepath.Join(dir, "instance"))
	if err != nil {
		return activate(discovery)
	}
	defer lock.Close()
	epoch := uint64(nonce())
	endpoint := filepath.Join(dir, fmt.Sprintf("%016x.sock", epoch))
	l, err := net.Listen("unix", endpoint)
	if err != nil {
		return err
	}
	defer l.Close()
	defer os.Remove(endpoint)
	record, err := packet((scope{host: epoch}).frame(pb.DesktopFrame_WELCOME, 0, 0, []byte(endpoint)), handshakeLimit)
	if err != nil {
		return err
	}
	if err = os.WriteFile(discovery+".tmp", record, 0600); err != nil {
		return err
	}
	if err = os.Rename(discovery+".tmp", discovery); err != nil {
		return err
	}
	defer os.Remove(discovery)
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	h := &host{ctx: ctx, cancel: cancel, epoch: epoch, session: uint64(nonce()), endpoint: endpoint, executable: executable}
	slots := make(chan struct{}, 16)
	go func() {
		for {
			c, err := l.Accept()
			if err != nil {
				return
			}
			select {
			case slots <- struct{}{}:
				go func() { defer func() { <-slots }(); defer c.Close(); h.accept(c) }()
			default:
				c.Close()
			}
		}
	}()
	go func() {
		<-h.shell.started()
		if err := h.show(nil); err != nil {
			cancel()
		}
	}()
	go func() { <-ctx.Done(); h.shell.quit() }()
	h.shell.run(h.action)
	cancel()
	h.attachMu.Lock()
	h.current.Swap(nil).close()
	h.attachMu.Unlock()
	return nil
}

func activate(discovery string) error {
	for i := 0; i < 20; i++ {
		if b, err := os.ReadFile(discovery); err == nil {
			if f, err := readFrame(bytes.NewReader(b), handshakeLimit); err == nil {
				s := scope{host: f.HostEpoch}
				path := string(f.Payload)
				if path != filepath.Join(filepath.Dir(discovery), fmt.Sprintf("%016x.sock", s.host)) {
					return errScope
				}
				if c, err := net.DialTimeout("unix", path, time.Second); err == nil {
					defer c.Close()
					c.SetDeadline(time.Now().Add(3 * time.Second))
					for _, m := range []*frame{s.frame(pb.DesktopFrame_HELLO, 0, 0, nil), s.frame(pb.DesktopFrame_REQUEST, 1, pb.DesktopMethod_ACTIVATE, nil)} {
						m.TimeoutMs = 2000
						data, err := packet(m, handshakeLimit)
						if err != nil {
							return err
						}
						if err = writeFull(c, data); err != nil {
							return err
						}
						r, err := readFrame(c, handshakeLimit)
						if err != nil {
							return err
						}
						if !s.matches(r) || r.Kind == pb.DesktopFrame_ERROR {
							return errScope
						}
					}
					return nil
				}
			}
		}
		time.Sleep(50 * time.Millisecond)
	}
	return errors.New("AirIM is busy or the running host is unreachable")
}

func (h *host) show(w *pb.DesktopWindow) error {
	if w == nil {
		w = &pb.DesktopWindow{Action: pb.DesktopWindow_SHOW}
	}
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.ui == nil {
		if err := h.spawn(false); err != nil {
			return err
		}
	}
	u := h.ui
	if u.detaching {
		u.reopen = true
	}
	if !u.ready || u.detaching || u.control == nil || u.control.ctx.Err() != nil {
		if u.ready {
			u.reopen = true
		}
		u.pending = w
		return nil
	}
	u.control.event(pb.DesktopMethod_WINDOW, w)
	return nil
}

// Caller holds h.mu. The pipe is inherited only by the spawned renderer, and
// is closed on delivery. No credentials in command lines or discovery files.
func (h *host) spawn(call bool) error {
	if h.ctx.Err() != nil {
		return errScope
	}
	c := &child{scope: scope{h.epoch, h.session, uint64(nonce())}, proof: randomKey()}
	role := pb.DesktopHello_CONTROL
	if call {
		role = pb.DesktopHello_CALL_CONTROL
	}
	hello := &pb.DesktopHello{Role: role, Proof: c.proof, Endpoint: h.endpoint}
	b, err := packet(c.frame(pb.DesktopFrame_HELLO, 0, 0, encode(hello)), handshakeLimit)
	if err != nil {
		return err
	}
	cmd := exec.Command(h.executable, "--airim-child")
	cmd.Dir = filepath.Dir(h.executable)
	cmd.Env = append(os.Environ(), "AIRIM_CHILD=1")
	cmd.Stdin = bytes.NewReader(b)
	if err = cmd.Start(); err != nil {
		return err
	}
	c.cmd = cmd
	if call {
		h.call = c
	} else {
		h.ui = c
	}
	go func() {
		cmd.Wait()
		h.mu.Lock()
		if call {
			h.call = nil
		} else {
			h.ui = nil
			h.background()
		}
		if c.control != nil {
			c.control.stop()
		}
		if c.data != nil {
			c.data.stop()
		}
		again, pending := c.reopen, c.pending
		h.mu.Unlock()
		if !call {
			if d := h.current.Load(); d != nil {
				d.media.release(c.peer)
			}
		}
		if call {
			if d := h.current.Load(); d != nil {
				d.calls.departed(c.peer)
			}
		} else if again {
			h.show(pending)
		} else if !h.shell.available() || h.current.Load() == nil {
			h.cancel()
		}
	}()
	return nil
}

func (h *host) accept(c net.Conn) {
	c.SetDeadline(time.Now().Add(2 * time.Second))
	f, err := readFrame(c, handshakeLimit)
	if err != nil || f.Kind != pb.DesktopFrame_HELLO || f.RequestId != 0 || f.HostEpoch != h.epoch || f.More {
		return
	}
	hello := new(pb.DesktopHello)
	if proto.Unmarshal(f.Payload, hello) != nil {
		return
	}
	p := newConnection(h.ctx, c, scope{h.epoch, f.SessionEpoch, f.PeerEpoch}, hello.Role)
	defer p.stop()
	welcome := &pb.DesktopHello{Role: p.role, Tray: h.shell.available()}
	h.mu.Lock()
	ok := h.authorize(p, welcome, hello.Proof)
	h.mu.Unlock()
	if !ok {
		return
	}
	if p.role == pb.DesktopHello_CONTROL {
		defer func() {
			h.mu.Lock()
			defer h.mu.Unlock()
			if u := h.ui; u != nil && u.control == p {
				if u.data != nil {
					u.data.stop()
				}
				h.background()
			}
		}()
	}
	if err = p.send(p.frame(pb.DesktopFrame_WELCOME, 0, 0, encode(welcome))); err != nil {
		return
	}
	c.SetDeadline(time.Time{})
	p.serve(h.handle)
}

func (h *host) authorize(p *connection, w *pb.DesktopHello, proof []byte) bool {
	if p.role == pb.DesktopHello_LAUNCHER {
		return p.session == 0 && p.peer == 0
	}
	c := h.ui
	if p.role == pb.DesktopHello_CALL_CONTROL {
		c = h.call
	}
	if c == nil || p.scope != c.scope || len(proof) != 32 {
		return false
	}
	if p.role == pb.DesktopHello_DATA {
		if c.control == nil || c.control.ctx.Err() != nil || subtle.ConstantTimeCompare(c.dataProof, proof) != 1 {
			return false
		}
		c.dataProof = nil
		c.data = p
		return true
	}
	if p.role != pb.DesktopHello_CONTROL && p.role != pb.DesktopHello_CALL_CONTROL || subtle.ConstantTimeCompare(c.proof, proof) != 1 {
		return false
	}
	c.proof = nil
	c.control = p
	if p.role == pb.DesktopHello_CONTROL {
		c.dataProof = randomKey()
		w.Proof = c.dataProof
	}
	return true
}
func (h *host) background() {
	was := h.foreground.Swap(0)
	if d := h.current.Load(); d != nil {
		if was != 0 {
			go d.calls.focus()
		}
		d.client.Runtime().SetRealtimeMode(pb.RealtimeMode_BACKGROUND)
	}
}
func (h *host) uiEvent(m method, v proto.Message) {
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.ui != nil && h.ui.ready && !h.ui.detaching {
		h.ui.control.event(m, v)
	}
}
func (h *host) callEvent(m method, v proto.Message) {
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.call != nil {
		h.call.control.event(m, v)
	}
}
func (h *host) window(p *connection, w *pb.DesktopWindow) (proto.Message, error) {
	if p.role == pb.DesktopHello_CALL_CONTROL {
		if d := h.current.Load(); d != nil {
			return d.calls.window(p, w)
		}
		return nil, errScope
	}
	h.mu.Lock()
	defer h.mu.Unlock()
	u := h.ui
	if u == nil || u.control != p {
		return nil, errScope
	}
	switch w.Action {
	case pb.DesktopWindow_READY:
		u.ready = true
		if d := h.current.Load(); d != nil {
			owner, auth, _ := d.store.identity()
			if d.locationOwner == owner && d.locationDevice == auth.GetDeviceId() && auth.GetSessionToken() != "" && u.pending.GetChat() == nil && u.pending.GetReference() == "" && u.pending.GetAction() == pb.DesktopWindow_SHOW {
				w.Chat = d.location
			}
			// The runtime may already be connected before the renderer attaches.
			// Replay the current status; the UI only learns it from lifecycle events.
			if d.online.Load() {
				p.event(pb.DesktopMethod_RUNTIME_EVENT, &pb.RuntimeEvent{Kind: pb.EventKind_CONNECTED})
			}
			// Cover a commit or call arriving between the initial read and subscription.
			p.event(pb.DesktopMethod_RUNTIME_EVENT, &pb.RuntimeEvent{Kind: pb.EventKind_STATE})
			go func() { d.calls.mu.Lock(); defer d.calls.mu.Unlock(); d.calls.summary() }()
		}
		if u.pending != nil && (u.pending.Chat != nil || u.pending.Reference != "" || u.pending.Action != pb.DesktopWindow_SHOW) {
			p.event(pb.DesktopMethod_WINDOW, u.pending)
			u.pending = nil
		}
	case pb.DesktopWindow_VISIBLE:
		if w.Active {
			was := h.foreground.Swap(time.Now().Add(8 * time.Second).UnixMilli())
			if d := h.current.Load(); d != nil {
				if was == 0 {
					go d.calls.focus()
				}
				d.client.Runtime().SetRealtimeMode(pb.RealtimeMode_FOREGROUND)
			}
		} else {
			h.background()
		}
	case pb.DesktopWindow_HIDDEN:
		if !h.shell.available() {
			return nil, errors.New("tray unavailable")
		}
		if d := h.current.Load(); d != nil {
			owner, auth, _ := d.store.identity()
			d.location, d.locationOwner, d.locationDevice = w.Chat, owner, auth.GetDeviceId()
		}
		h.background()
	case pb.DesktopWindow_RESUME:
		u.reopen = true
		h.session = uint64(nonce())
		fallthrough
	case pb.DesktopWindow_DETACH:
		u.detaching = true
		h.background()
	case pb.DesktopWindow_EXIT:
		time.AfterFunc(100*time.Millisecond, h.cancel)
	case pb.DesktopWindow_SETTINGS:
		d := h.current.Load()
		if d == nil {
			return nil, errScope
		}
		switch w.Reference {
		case "preview":
			if !d.paused() {
				go h.shell.notify(hash("local-preview")[:32], d.text("AirIM 测试通知", "AirIM test notification"))
			}
		case "pause":
			go d.alerts.clear()
		default:
			return nil, errScope
		}
	case pb.DesktopWindow_HOLD:
		h.shell.hold(w.Active)
	default:
		return nil, errScope
	}
	return w, nil
}
func (h *host) action(action int, ref string) {
	d := h.current.Load()
	switch action {
	case 1:
		h.show(nil)
	case 2:
		h.cancel()
	case 3:
		if d != nil {
			d.calls.answer(ref)
		}
	case 4:
		if d != nil {
			d.calls.reject(ref)
		}
	case 5:
		if d != nil {
			d.alerts.open(ref)
		} else {
			h.show(nil)
		}
	case 6:
		h.show(&pb.DesktopWindow{Action: pb.DesktopWindow_SETTINGS})
	case 7:
		if ref != "" && d != nil {
			d.calls.action(ref, false)
		} else {
			h.callEvent(pb.DesktopMethod_WINDOW, &pb.DesktopWindow{})
		}
	case 10:
		if d != nil {
			d.calls.action(ref, true)
		}
	case 8:
		if d != nil {
			d.calls.wake()
		}
	}
}
