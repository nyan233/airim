package main

import (
	"crypto/tls"
	"errors"
	"net/http"
	"sync"
	"sync/atomic"
	"time"

	"github.com/lesismal/fib"
	fibhttp "github.com/lesismal/fib/http"
	fibtls "github.com/lesismal/fib/tls"
	"github.com/lesismal/fib/websocket"
)

const (
	maxPacketBytes = 256 << 10
	maxDevices     = 100_000
)

type wsListener struct {
	s       *Server
	engine  *fib.Engine
	done    chan struct{}
	errors  chan error
	mu      sync.Mutex
	closing bool
	conns   map[*wsConn]struct{}
	wg      sync.WaitGroup
}

func listenWS(s *Server, address string, tlsConfig *tls.Config) (*wsListener, error) {
	l := &wsListener{s: s, done: make(chan struct{}), errors: make(chan error, 1), conns: make(map[*wsConn]struct{})}
	ws := websocket.NewHandlerWithConfig(websocket.Config{
		Path: "/mqtt", Subprotocols: []string{"mqtt"},
		MaxMessageBytes: maxPacketBytes, MaxWriteQueueBytes: 512 << 10,
		// As before, credentials are in CONNECT. Browser clients need cross-origin WS.
		CheckOrigin: func(*http.Request) bool { return true },
	}, l)
	hc := fibhttp.DefaultConfig()
	hc.ReadHeaderTimeout = 5 * time.Second
	hc.IdleTimeout = 30 * time.Second
	hc.MaxHeaderBytes = 16 << 10
	hc.MaxBodyBytes = 1024
	var handler fib.Handler = fibhttp.NewHandlerWithConfig(hc, fibhttp.HandlerFunc(func(c *fibhttp.Context) {
		switch c.Request.URL.Path {
		case "/healthz", "/mqtt":
			if !s.ready.Load() {
				_ = c.Respond(http.StatusServiceUnavailable, "text/plain", nil)
				return
			}
		default:
			_ = c.Respond(http.StatusNotFound, "text/plain", nil)
			return
		}
		if c.Request.URL.Path == "/healthz" {
			_ = c.Respond(http.StatusOK, "text/plain", []byte("ready\n"))
			return
		}
		if c.Request.ProtoMajor != 1 {
			_ = c.Respond(http.StatusBadRequest, "text/plain", nil)
			return
		}
		// Upgrade writes the response, including handshake failures.
		_, _ = ws.Upgrade(c, nil)
	}))
	if tlsConfig != nil {
		handler = fibtls.NewServer(tlsConfig, handler)
	}
	cfg := fib.DefaultConfig()
	cfg.MaxConns = maxDevices + 256 // permit takeovers and health checks at capacity
	engine, err := fib.New(cfg, fib.Binding{Network: "tcp", Addr: address, Handler: handler})
	if err != nil {
		return nil, err
	}
	l.engine = engine
	go func() {
		defer close(l.done)
		if err := engine.Run(); err != nil {
			l.errors <- err
		}
	}()
	return l, nil
}

func (l *wsListener) Close() error {
	l.mu.Lock()
	l.closing = true
	l.mu.Unlock()
	l.engine.Stop()
	<-l.done
	err := l.engine.Close()
	l.mu.Lock()
	for w := range l.conns {
		w.finish()
	}
	l.mu.Unlock()
	l.wg.Wait()
	return err
}

// Only callbacks touch fib's borrowed input. Database calls and peer RPCs must
// never stall an event loop, including during a mass reconnect.
func (l *wsListener) OnOpen(c *websocket.Connection, _ *http.Request) {
	raw := c.Tunnel().Conn()
	if raw == nil || raw.SetReadDeadline(time.Now().Add(10*time.Second)) != nil {
		c.Abort(errClosed)
		return
	}
	w := &wsConn{listener: l, wire: wsWire{c, raw}}
	l.mu.Lock()
	if l.closing || !l.s.ready.Load() {
		l.mu.Unlock()
		c.Abort(errClosed)
		return
	}
	l.wg.Add(1)
	l.conns[w] = struct{}{}
	c.SetAttachment(w)
	l.mu.Unlock()
}

func (l *wsListener) OnMessage(c *websocket.Connection, op websocket.Opcode, data []byte) {
	w, ok := c.Attachment().(*wsConn)
	if !ok || op != websocket.Binary {
		c.Abort(errClosed)
		return
	}
	w.enqueue(data)
}

func (l *wsListener) OnClose(c *websocket.Connection, _ uint16, _ string, _ error) {
	if w, ok := c.Attachment().(*wsConn); ok {
		w.finish()
	}
}

var errClosed = errors.New("MQTT connection closed")

type packetWire interface {
	WriteBinary([]byte) error
	SetReadDeadline(time.Time) error
	Abort(error)
}

type wsWire struct {
	*websocket.Connection
	raw *fib.Connection
}

func (w wsWire) SetReadDeadline(t time.Time) error { return w.raw.SetReadDeadline(t) }
func (w wsWire) WriteBinary(p []byte) error {
	if err := w.raw.SetWriteDeadline(time.Now().Add(5 * time.Second)); err != nil {
		return err
	}
	return w.Connection.WriteBinary(p)
}

// An idle socket has no worker or permanent read/write buffer. One short-lived
// worker consumes complete MQTT packets in wire order, across WS boundaries.
type wsConn struct {
	listener *wsListener
	wire     packetWire
	mu       sync.Mutex
	buf      []byte
	running  bool
	closed   atomic.Bool
	deviceSession
}

func (w *wsConn) enqueue(data []byte) {
	if len(data) == 0 {
		return
	}
	w.mu.Lock()
	if w.closed.Load() {
		w.mu.Unlock()
		return
	}
	if len(data) > 2*maxPacketBytes-len(w.buf) {
		w.mu.Unlock()
		w.abort()
		return
	}
	w.buf = append(w.buf, data...)
	w.scheduleLocked()
	w.mu.Unlock()
}

func (w *wsConn) scheduleLocked() {
	if !w.running {
		w.running = true
		go w.drain()
	}
}

func (w *wsConn) finish() {
	w.mu.Lock()
	if !w.closed.Swap(true) {
		w.scheduleLocked()
	}
	w.mu.Unlock()
}

func (w *wsConn) abort() {
	w.finish()
	w.wire.Abort(errClosed)
}

func (w *wsConn) drain() {
	l := w.listener
	for {
		w.mu.Lock()
		if w.closed.Load() {
			w.buf = nil
			w.mu.Unlock()
			l.s.disconnected(w)
			l.mu.Lock()
			delete(l.conns, w)
			l.mu.Unlock()
			l.wg.Done()
			return
		}
		size, err := packetSize(w.buf)
		if err != nil {
			w.mu.Unlock()
			w.abort()
			continue
		}
		if size == 0 {
			w.running = false
			w.mu.Unlock()
			return
		}
		raw := w.buf[:size:size]
		w.buf = w.buf[size:]
		if len(w.buf) == 0 {
			w.buf = nil
		}
		w.mu.Unlock()
		if !l.s.handle(w, raw) {
			w.abort()
		}
	}
}
