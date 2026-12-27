package rpc

import (
	"bytes"
	"context"
	"errors"
	"net"
	"testing"
	"time"

	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	rpcerror "github.com/nyan233/littlerpc/core/protocol/error"
	"github.com/nyan233/littlerpc/core/stream"
	"google.golang.org/protobuf/types/known/emptypb"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

type loopbackRPC struct{}

func (*loopbackRPC) Empty(_ *lrpcctx.Context, req *emptypb.Empty) (*emptypb.Empty, error) {
	if req == nil {
		return nil, errors.New("expected an empty message")
	}
	return &emptypb.Empty{}, nil
}

func (*loopbackRPC) Echo(_ *lrpcctx.Context, req *wrapperspb.UInt64Value) (*wrapperspb.UInt64Value, error) {
	return req, nil
}

func startLoopback(t *testing.T, handler any) (context.Context, string) {
	t.Helper()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	addr := listener.Addr().String()
	if err := listener.Close(); err != nil {
		t.Fatal(err)
	}
	ctx, stop := context.WithTimeout(context.Background(), 5*time.Second)
	done := make(chan error, 1)
	go func() { done <- serveWithLifecycle(ctx, addr, "loopback", handler, "loopback-id", Lifecycle{}) }()
	t.Cleanup(func() {
		stop()
		select {
		case err := <-done:
			if err != nil {
				t.Error(err)
			}
		case <-time.After(5 * time.Second):
			t.Error("server did not stop")
		}
	})

	for {
		err := Call(ctx, addr, "loopback", "Empty", &emptypb.Empty{}, &emptypb.Empty{})
		if err == nil {
			break
		}
		var status rpcerror.LErrorDesc
		if !errors.As(err, &status) || status.Code() != rpcerror.ConnectionErr {
			t.Fatal(err)
		}
		time.Sleep(10 * time.Millisecond)
	}
	return ctx, addr
}

func TestLoopbackPBAndJSON(t *testing.T) {
	ctx, addr := startLoopback(t, &loopbackRPC{})
	body := []byte(`{"value":18446744073709551614}`)
	result, err := CallJSON(ctx, addr, "loopback", "Echo", body)
	if err != nil || !bytes.Equal(result, body) {
		t.Fatalf("JSON echo = %s, %v; want %s", result, err, body)
	}
	// A typed call can also select JSON. It still uses the codec, and
	// recycling its reply must not invalidate the previous byte response.
	reply := new(wrapperspb.UInt64Value)
	if err := CallWithCodec(ctx, addr, "loopback", "Echo", wrapperspb.UInt64(42), reply, "json"); err != nil || reply.Value != 42 || !bytes.Equal(result, body) {
		t.Fatalf("typed JSON echo = %v, %v; previous reply = %s", reply, err, result)
	}
}

func (s *loopbackRPC) Watch(ctx *lrpcctx.Context, out *stream.Sender[wrapperspb.StringValue], req *emptypb.Empty) error {
	return ServeStream(ctx, out, req, func(ctx context.Context, req *emptypb.Empty, send func(*wrapperspb.StringValue) error) error {
		if req == nil {
			return errors.New("empty request lost")
		}
		if _, ok := ctx.Deadline(); ok {
			return errors.New("stream inherited a unary deadline")
		}
		if err := send(wrapperspb.String(HeadersFromContext(ctx).ReqID)); err != nil {
			return err
		}
		<-ctx.Done()
		return nil
	})
}

func TestServerStreamSharesHeadersAndDrainsOnShutdown(t *testing.T) {
	_, addr := startLoopback(t, &loopbackRPC{})
	ctx := WithHeaders(context.Background(), Headers{ReqID: "watch-trace"})
	for _, scheme := range []string{"", "json"} {
		receiver, err := OpenServerStream[wrapperspb.StringValue](ctx, addr, "loopback", "Watch", &emptypb.Empty{}, scheme)
		if err != nil {
			t.Fatal(err)
		}
		stop := time.AfterFunc(5*time.Second, func() { _ = receiver.Close() })
		got, err := receiver.Recv()
		stop.Stop()
		if err != nil || got.GetValue() != "watch-trace" {
			t.Fatalf("stream %q response = %v, %v", scheme, got, err)
		}
		if scheme == "" {
			_ = receiver.Close()
		}
		// Leave the JSON watch active. Server shutdown must cancel the
		// handler without waiting for the client to close first.
	}
}

type blockingRPC struct {
	loopbackRPC
	started chan struct{}
	release chan struct{}
}

func (s *blockingRPC) Wait(ctx *lrpcctx.Context, req *emptypb.Empty) (*emptypb.Empty, error) {
	close(s.started)
	select {
	case <-ctx.Done():
	case <-s.release:
	}
	return req, nil
}

func TestCancelInFlightJSON(t *testing.T) {
	s := &blockingRPC{started: make(chan struct{}), release: make(chan struct{})}
	base, addr := startLoopback(t, s)
	defer close(s.release)
	ctx, cancel := context.WithCancel(base)
	defer cancel()
	done := make(chan error, 1)
	go func() {
		_, err := CallJSON(ctx, addr, "loopback", "Wait", []byte("{}"))
		done <- err
	}()
	select {
	case <-s.started:
		cancel()
	case err := <-done:
		t.Fatalf("call returned before reaching the server: %v", err)
	case <-base.Done():
		t.Fatal("call did not reach the server")
	}
	select {
	case err := <-done:
		if !errors.Is(err, context.Canceled) {
			t.Fatalf("canceled JSON call returned %v", err)
		}
	case <-time.After(time.Second):
		t.Fatal("JSON call waited for a reply after cancellation")
	}
}

func TestMetricsRPCUsesExistingListener(t *testing.T) {
	ctx, addr := startLoopback(t, &loopbackRPC{})
	body, err := FetchMetrics(ctx, addr)
	if err != nil {
		t.Fatal(err)
	}
	for _, want := range []string{
		"go_goroutines ",
		`airim_rpc_requests_total{method="loopback.Empty",result="ok"} 1`,
		`airim_rpc_request_duration_seconds_count{method="loopback.Empty"} 1`,
	} {
		if !bytes.Contains(body, []byte(want)) {
			t.Errorf("metrics snapshot does not contain %q", want)
		}
	}
	gateway := WithHeaders(ctx, Headers{FromService: "gateway"})
	if _, err := FetchMetrics(gateway, addr); err == nil {
		t.Fatal("gateway was allowed to fetch internal metrics")
	}
}
