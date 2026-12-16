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
