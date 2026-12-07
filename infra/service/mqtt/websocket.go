package main

import (
	"context"
	"crypto/tls"
	"errors"
	"io"
	"log/slog"
	"net"
	"net/http"
	"sync"
	"sync/atomic"
	"time"

	"github.com/gorilla/websocket"
	mochi "github.com/mochi-mqtt/server/v2"
	"github.com/mochi-mqtt/server/v2/listeners"
)

// Own the HTTP listener so bind/TLS failures are startup errors and readiness
// is observable. The byte adapter follows Mochi's Websocket listener protocol.
type wsListener struct {
	s           *Server
	address     string
	tls         *tls.Config
	netListener net.Listener
	http        *http.Server
	mu          sync.Mutex
	closing     bool
	connections map[*wsConn]bool
	wg          sync.WaitGroup
	errors      chan error
}

func (l *wsListener) ID() string      { return "mqtt_ws" }
func (l *wsListener) Address() string { return l.address }
func (l *wsListener) Protocol() string {
	if l.tls != nil {
		return "wss"
	}
	return "ws"
}
func (l *wsListener) Init(*slog.Logger) error {
	if l.netListener == nil {
		listener, err := net.Listen("tcp", l.address)
		if err != nil {
			return err
		}
		l.netListener = listener
	}
	l.connections = map[*wsConn]bool{}
	if l.tls != nil {
		l.netListener = tls.NewListener(l.netListener, l.tls)
	}
	return nil
}

func (l *wsListener) Serve(establish listeners.EstablishFn) {
	upgrader := websocket.Upgrader{Subprotocols: []string{"mqtt"}, HandshakeTimeout: 5 * time.Second, CheckOrigin: func(*http.Request) bool { return true }}
	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", func(w http.ResponseWriter, r *http.Request) {
		if !l.s.ready.Load() {
			http.Error(w, "not ready", http.StatusServiceUnavailable)
			return
		}
		w.WriteHeader(http.StatusOK)
		_, _ = io.WriteString(w, "ready\n")
	})
	mux.HandleFunc("/mqtt", func(w http.ResponseWriter, r *http.Request) {
		if !l.s.ready.Load() {
			http.Error(w, "not ready", http.StatusServiceUnavailable)
			return
		}
		c, err := upgrader.Upgrade(w, r, nil)
		if err != nil {
			return
		}
		c.SetReadLimit(256 << 10)
		conn := &wsConn{Conn: c.UnderlyingConn(), ws: c, handshakeDone: make(chan struct{})}
		_ = conn.SetReadDeadline(time.Now().Add(10 * time.Second))
		l.mu.Lock()
		if l.closing {
			l.mu.Unlock()
			_ = c.Close()
			return
		}
		l.connections[conn] = true
		l.wg.Add(1)
		l.mu.Unlock()
		defer func() { l.mu.Lock(); delete(l.connections, conn); l.mu.Unlock(); l.wg.Done() }()
		defer c.Close()
		err = establish(l.ID(), conn)
		conn.finishHandshake()
		l.s.closedConnection(conn, err)
	})
	l.mu.Lock()
	if l.closing {
		l.mu.Unlock()
		return
	}
	l.http = &http.Server{Handler: mux, ReadHeaderTimeout: 5 * time.Second, IdleTimeout: 30 * time.Second, MaxHeaderBytes: 16 << 10}
	httpServer := l.http
	l.mu.Unlock()
	if err := httpServer.Serve(l.netListener); err != nil && !errors.Is(err, http.ErrServerClosed) && !errors.Is(err, net.ErrClosed) {
		select {
		case l.errors <- err:
		default:
		}
	}
}

func (l *wsListener) Close(closeClients listeners.CloseFn) {
	l.mu.Lock()
	l.closing = true
	var connections []*wsConn
	for c := range l.connections {
		connections = append(connections, c)
	}
	httpServer := l.http
	l.mu.Unlock()
	if l.netListener != nil {
		_ = l.netListener.Close()
	}
	for _, c := range connections {
		_ = c.Close()
	}
	closeClients(l.ID())
	if httpServer != nil {
		ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		_ = httpServer.Shutdown(ctx)
		cancel()
	}
	l.wg.Wait()
}

type wsConn struct {
	net.Conn
	ws                            *websocket.Conn
	reader                        io.Reader
	writeMu                       sync.Mutex
	handshakeOnce                 sync.Once
	handshakeDone                 chan struct{}
	release                       func()
	active                        atomic.Bool
	deviceID, connectionID, topic string
	userID, keyVersion            int64
	client                        *mochi.Client
}

func (c *wsConn) finishHandshake() {
	c.handshakeOnce.Do(func() {
		if c.release != nil {
			c.release()
		}
		close(c.handshakeDone)
	})
}
func (c *wsConn) Read(p []byte) (int, error) {
	for {
		if c.reader == nil {
			kind, reader, err := c.ws.NextReader()
			if err != nil {
				return 0, err
			}
			if kind != websocket.BinaryMessage {
				return 0, errors.New("MQTT requires binary websocket frames")
			}
			c.reader = reader
		}
		n, err := c.reader.Read(p)
		if errors.Is(err, io.EOF) {
			c.reader = nil
			if n == 0 {
				continue
			}
			return n, nil
		}
		return n, err
	}
}
func (c *wsConn) Write(p []byte) (int, error) {
	c.writeMu.Lock()
	defer c.writeMu.Unlock()
	_ = c.ws.SetWriteDeadline(time.Now().Add(5 * time.Second))
	if err := c.ws.WriteMessage(websocket.BinaryMessage, p); err != nil {
		return 0, err
	}
	return len(p), nil
}
