package desktop

import (
	"bytes"
	"context"
	"encoding/binary"
	"io"
	"net"
	"testing"
	"time"

	"github.com/nyan233/airim/client/pb"
	"google.golang.org/protobuf/proto"
)

type shortWriter struct{ bytes.Buffer }

func (w *shortWriter) Write(p []byte) (int, error) { return w.Buffer.Write(p[:min(3, len(p))]) }
func TestFrames(t *testing.T) {
	s := scope{3, 4, 5}
	f := s.frame(pb.DesktopFrame_REQUEST, 1<<54+1, pb.DesktopMethod_PAGE, []byte("中文"))
	b, _ := packet(f, controlLimit)
	var w shortWriter
	if err := writeFull(&w, append(b, b...)); err != nil {
		t.Fatal(err)
	}
	for range 2 {
		v, err := readFrame(&w, controlLimit)
		if err != nil || !proto.Equal(f, v) {
			t.Fatal(err, v)
		}
	}
	for _, bad := range [][]byte{b[:1], b[:len(b)-1], make([]byte, 4), binary.BigEndian.AppendUint32(nil, dataLimit+1)} {
		if _, err := readFrame(bytes.NewReader(bad), dataLimit); err == nil {
			t.Fatal("accepted malformed size")
		}
	}
	if allowed(pb.DesktopHello_CALL_CONTROL, pb.DesktopMethod_PAGE) || allowed(pb.DesktopHello_LAUNCHER, pb.DesktopMethod_INVOKE) {
		t.Fatal("role escalation")
	}
}
func TestTransport(t *testing.T) {
	a, b := net.Pipe()
	defer b.Close()
	b.SetDeadline(time.Now().Add(3 * time.Second))
	s := scope{1, 2, 3}
	p := newConnection(context.Background(), a, s, pb.DesktopHello_DATA)
	go p.serve(func(ctx context.Context, c *connection, f *frame) (proto.Message, error) {
		if f.RequestId == 1 {
			<-ctx.Done()
			return nil, ctx.Err()
		}
		return &pb.DesktopMedia{Data: f.Payload}, nil
	})
	for _, id := range []uint64{1, 2} {
		f := s.frame(pb.DesktopFrame_REQUEST, id, pb.DesktopMethod_CACHE, []byte("a"))
		f.TimeoutMs = 2000
		wire, _ := packet(f, dataLimit)
		if err := writeFull(b, wire); err != nil {
			t.Fatal(err)
		}
	}
	r, err := readFrame(b, dataLimit)
	if err != nil || r.RequestId != 2 {
		t.Fatal(err)
	}
	wire, _ := packet(s.frame(pb.DesktopFrame_CANCEL, 1, pb.DesktopMethod_CACHE, nil), dataLimit)
	writeFull(b, wire)
	r, err = readFrame(b, dataLimit)
	if err != nil || r.Kind != pb.DesktopFrame_ERROR {
		t.Fatal(err)
	}
	s.session++
	wire, _ = packet(s.frame(pb.DesktopFrame_REQUEST, 3, pb.DesktopMethod_CACHE, nil), dataLimit)
	writeFull(b, wire)
	if _, err = readFrame(b, dataLimit); err != io.EOF {
		t.Fatal(err)
	}
}
