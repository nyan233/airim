package desktop

import (
	"context"
	"encoding/binary"
	"errors"
	"io"
	"net"
	"sync"
	"time"

	"github.com/nyan233/airim/client/core"
	"github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

const (
	major          = 1
	handshakeLimit = 4096
	controlLimit   = 64 << 10
	dataLimit      = 1 << 20
	maxBody        = 16 << 20
)

type frame = pb.DesktopFrame
type method = pb.DesktopMethod

var errFrame = errors.New("invalid desktop frame")

func readFrame(r io.Reader, limit int) (*frame, error) {
	var header [4]byte
	if _, err := io.ReadFull(r, header[:]); err != nil {
		return nil, err
	}
	n := binary.BigEndian.Uint32(header[:])
	if n == 0 || n > uint32(limit) {
		return nil, errFrame
	}
	b := make([]byte, n)
	if _, err := io.ReadFull(r, b); err != nil {
		return nil, err
	}
	f := new(frame)
	if proto.Unmarshal(b, f) != nil || f.Major != major {
		return nil, errFrame
	}
	return f, nil
}

func packet(f *frame, limit int) ([]byte, error) {
	n := proto.Size(f)
	if n == 0 || n > limit {
		return nil, errFrame
	}
	b := make([]byte, 4, n+4)
	binary.BigEndian.PutUint32(b, uint32(n))
	return proto.MarshalOptions{}.MarshalAppend(b, f)
}
func writeFull(w io.Writer, b []byte) error {
	for len(b) > 0 {
		n, err := w.Write(b)
		if err != nil {
			return err
		}
		if n <= 0 {
			return io.ErrShortWrite
		}
		b = b[n:]
	}
	return nil
}

type scope struct{ host, session, peer uint64 }

func (s scope) frame(kind pb.DesktopFrame_Kind, id uint64, m method, data []byte) *frame {
	return &frame{Major: major, Kind: kind, RequestId: id, HostEpoch: s.host, SessionEpoch: s.session, PeerEpoch: s.peer, MethodId: m, Payload: data}
}
func (s scope) matches(f *frame) bool {
	return s.host == f.HostEpoch && s.session == f.SessionEpoch && s.peer == f.PeerEpoch
}

type connection struct {
	scope
	role pb.DesktopHello_Role
	net.Conn
	// Writes have their own deadline and never run on the runtime event pump.
	writes  sync.Mutex
	events  chan *frame
	refresh chan struct{}
	ctx     context.Context
	stop    context.CancelFunc
}

func newConnection(ctx context.Context, c net.Conn, s scope, role pb.DesktopHello_Role) *connection {
	ctx, stop := context.WithCancel(ctx)
	p := &connection{scope: s, role: role, Conn: c, events: make(chan *frame, 4), refresh: make(chan struct{}, 1), ctx: ctx, stop: stop}
	context.AfterFunc(ctx, func() { c.Close() })
	return p
}
func (p *connection) limit() int {
	if p.role == pb.DesktopHello_DATA {
		return dataLimit
	}
	return controlLimit
}
func (p *connection) send(f *frame) error {
	p.writes.Lock()
	defer p.writes.Unlock()
	p.SetWriteDeadline(time.Now().Add(5 * time.Second))
	data := f.Payload
	if len(data) > maxBody {
		return errFrame
	}
	for {
		n := min(len(data), p.limit()-128)
		f.Payload = data[:n]
		data = data[n:]
		f.More = len(data) > 0
		b, err := packet(f, p.limit())
		if err != nil {
			return err
		}
		if err = writeFull(p.Conn, b); err != nil {
			return err
		}
		if !f.More {
			return nil
		}
	}
}
func (p *connection) event(m method, v proto.Message) {
	if p == nil || p.ctx.Err() != nil {
		return
	}
	keep := false
	if e, ok := v.(*pb.RuntimeEvent); ok && m == pb.DesktopMethod_RUNTIME_EVENT {
		switch e.GetKind() {
		case pb.EventKind_CONNECTED, pb.EventKind_DISCONNECTED, pb.EventKind_ERROR:
			keep = true
		}
	}
	if m == pb.DesktopMethod_RUNTIME_EVENT && !keep && len(p.events) >= 2 {
		// The UI can reconstruct chat changes from its last SQLite revision.
		select {
		case p.refresh <- struct{}{}:
		default:
		}
		return
	}
	data, err := proto.Marshal(v)
	if err != nil || len(data) > controlLimit-128 {
		p.stop()
		return
	}
	f := p.frame(pb.DesktopFrame_EVENT, 0, m, data)
	select {
	case p.events <- f:
		return
	default:
	}
	if keep {
		// Connection status and errors cannot be reconstructed from a snapshot.
		// Make room by discarding the oldest queued frame; the latest status wins.
		select {
		case <-p.events:
		default:
		}
		select {
		case p.events <- f:
			return
		default:
		}
	}
	p.stop()
}

type handler func(context.Context, *connection, *frame) (proto.Message, error)

func (p *connection) serve(handle handler) {
	defer p.stop()
	go func() {
		for {
			select {
			case <-p.ctx.Done():
				return
			case <-p.refresh:
				e := p.frame(pb.DesktopFrame_EVENT, 0, pb.DesktopMethod_RUNTIME_EVENT, encode(&pb.RuntimeEvent{Kind: pb.EventKind_STATE}))
				if p.send(e) != nil {
					p.stop()
					return
				}
			case e := <-p.events:
				if p.send(e) != nil {
					p.stop()
					return
				}
			}
		}
	}()
	var mu sync.Mutex
	pending := map[uint64]context.CancelFunc{}
	var last uint64
	var inFlight int
	for {
		f, err := readFrame(p.Conn, p.limit())
		if err != nil || !p.matches(f) || f.RequestId == 0 {
			return
		}
		if f.Kind == pb.DesktopFrame_CANCEL {
			mu.Lock()
			if cancel := pending[f.RequestId]; cancel != nil {
				cancel()
			}
			mu.Unlock()
			continue
		}
		if f.Kind != pb.DesktopFrame_REQUEST || f.RequestId <= last || !allowed(p.role, f.MethodId) {
			return
		}
		last = f.RequestId
		if f.More {
			p.SetReadDeadline(time.Now().Add(5 * time.Second))
		}
		for f.More {
			next, err := readFrame(p.Conn, p.limit())
			if err != nil || !p.matches(next) || next.Kind != f.Kind || next.RequestId != last || next.MethodId != f.MethodId || len(next.Payload) == 0 || len(f.Payload)+len(next.Payload) > maxBody {
				return
			}
			f.Payload = append(f.Payload, next.Payload...)
			f.More = next.More
		}
		p.SetReadDeadline(time.Time{})
		mu.Lock()
		if len(pending) >= 32 || inFlight+len(f.Payload) > 2*maxBody {
			mu.Unlock()
			return
		}
		ctx, cancel := context.WithTimeout(p.ctx, time.Duration(min(max(1, f.TimeoutMs), 90000))*time.Millisecond)
		pending[last] = cancel
		inFlight += len(f.Payload)
		mu.Unlock()
		go func() {
			defer func() { cancel(); mu.Lock(); delete(pending, f.RequestId); inFlight -= len(f.Payload); mu.Unlock() }()
			v, err := handle(ctx, p, f)
			if err == nil {
				err = ctx.Err()
			}
			kind := pb.DesktopFrame_RESPONSE
			if err != nil {
				kind = pb.DesktopFrame_ERROR
				v = core.ErrorStatus(err)
			}
			b, err := proto.Marshal(v)
			if err != nil || p.send(p.frame(kind, f.RequestId, f.MethodId, b)) != nil {
				p.stop()
			}
		}()
	}
}

func allowed(r pb.DesktopHello_Role, m method) bool {
	switch r {
	case pb.DesktopHello_LAUNCHER:
		return m == pb.DesktopMethod_ACTIVATE
	case pb.DesktopHello_CONTROL:
		return m == pb.DesktopMethod_ATTACH || m == pb.DesktopMethod_WINDOW || m == pb.DesktopMethod_CALL
	case pb.DesktopHello_DATA:
		return m == pb.DesktopMethod_PAGE || m == pb.DesktopMethod_INVOKE || m == pb.DesktopMethod_CACHE || m == pb.DesktopMethod_PRIVATE_STORAGE
	case pb.DesktopHello_CALL_CONTROL:
		return m == pb.DesktopMethod_CALL || m == pb.DesktopMethod_INVOKE || m == pb.DesktopMethod_WINDOW
	}
	return false
}
