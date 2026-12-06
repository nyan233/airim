package rpc

import (
	"context"
	"testing"
	"time"

	jsoncodec "github.com/nyan233/jjs-go"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

type headerRPC struct{ loopbackRPC }

func (*headerRPC) Inspect(ctx *lrpcctx.Context, _ *wrapperspb.StringValue) (*wrapperspb.StringValue, error) {
	data, err := jsoncodec.Marshal(HeadersFromContext(ctx))
	return wrapperspb.String(string(data)), err
}

type callPair struct {
	Current Headers
	Child   Headers
}

func (*headerRPC) Forward(ctx *lrpcctx.Context, req *wrapperspb.StringValue) (*wrapperspb.StringValue, error) {
	current := HeadersFromContext(ctx)
	child, cancel := context.WithTimeout(ctx, time.Second)
	defer cancel()
	headers := HeadersFromContext(child)
	headers.FromService = "relay"
	child = WithHeaders(child, headers)
	reply := new(wrapperspb.StringValue)
	if err := Call(child, req.Value, "loopback", "Inspect", wrapperspb.String(""), reply); err != nil {
		return nil, err
	}
	var received Headers
	if err := jsoncodec.Unmarshal([]byte(reply.Value), &received); err != nil {
		return nil, err
	}
	data, err := jsoncodec.Marshal(callPair{Current: current, Child: received})
	return wrapperspb.String(string(data)), err
}

func TestHeadersAcrossRPC(t *testing.T) {
	base, addr := startLoopback(t, &headerRPC{})
	headers := Headers{FromService: "profile", ReqID: "req-789"}
	ctx := WithHeaders(base, headers)
	child, cancel := context.WithTimeout(ctx, 3*time.Second)
	defer cancel()

	reply := new(wrapperspb.StringValue)
	if err := Call(child, addr, "loopback", "Inspect", wrapperspb.String(""), reply); err != nil {
		t.Fatal(err)
	}
	var first Headers
	if err := jsoncodec.Unmarshal([]byte(reply.Value), &first); err != nil {
		t.Fatal(err)
	}
	if first.CallFromID != 0 || first.CallID == 0 || first.FromService != headers.FromService || first.ReqID != headers.ReqID {
		t.Fatalf("initial call headers = %+v", first)
	}

	body, err := CallJSON(child, addr, "loopback", "Inspect", []byte(`{"value":""}`))
	if err != nil {
		t.Fatal(err)
	}
	var jsonReply wrapperspb.StringValue
	if err := jsoncodec.Unmarshal(body, &jsonReply); err != nil {
		t.Fatal(err)
	}
	var second Headers
	if err := jsoncodec.Unmarshal([]byte(jsonReply.Value), &second); err != nil {
		t.Fatal(err)
	}
	if second.CallFromID != 0 || second.CallID == 0 || second.CallID == first.CallID || second.ReqID != headers.ReqID {
		t.Fatalf("JSON call headers = %+v", second)
	}

	if err := Call(child, addr, "loopback", "Forward", wrapperspb.String(addr), reply); err != nil {
		t.Fatal(err)
	}
	var pair callPair
	if err := jsoncodec.Unmarshal([]byte(reply.Value), &pair); err != nil {
		t.Fatal(err)
	}
	if pair.Current.CallFromID != 0 || pair.Current.CallID == 0 ||
		pair.Child.CallFromID != pair.Current.CallID || pair.Child.CallID == 0 || pair.Child.CallID == pair.Current.CallID ||
		pair.Child.FromService != "relay" || pair.Child.ReqID != headers.ReqID {
		t.Fatalf("forwarded headers = %+v", pair)
	}
	if got := HeadersFromContext(ctx); got != headers {
		t.Fatalf("parent headers changed to %+v", got)
	}

	// The server uses the incoming call_id as parent, replacing call_from_id.
	explicit := WithHeaders(base, Headers{CallFromID: 99, CallID: ^uint64(0)})
	if err := Call(explicit, addr, "loopback", "Inspect", wrapperspb.String(""), reply); err != nil {
		t.Fatal(err)
	}
	var received Headers
	if err := jsoncodec.Unmarshal([]byte(reply.Value), &received); err != nil {
		t.Fatal(err)
	}
	if received.CallFromID != ^uint64(0) || received.CallID == 0 || received.CallID == received.CallFromID {
		t.Fatalf("explicit parent headers = %+v", received)
	}

	if err := Call(base, addr, "loopback", "Inspect", wrapperspb.String(""), reply); err != nil {
		t.Fatal(err)
	}
	if err := jsoncodec.Unmarshal([]byte(reply.Value), &received); err != nil {
		t.Fatal(err)
	}
	if received.FromService != "" || received.ReqID != "" || received.CallFromID != 0 || received.CallID == 0 {
		t.Fatalf("headers leaked between requests: %+v", received)
	}
}

func TestOutgoingCallsUseLocalServiceAsCaller(t *testing.T) {
	previous := localService
	localService = "profile"
	t.Cleanup(func() { localService = previous })

	base, addr := startLoopback(t, &headerRPC{})
	ctx := WithHeaders(base, Headers{FromService: "gateway", ReqID: "req-local"})
	reply := new(wrapperspb.StringValue)
	if err := Call(ctx, addr, "loopback", "Inspect", wrapperspb.String(""), reply); err != nil {
		t.Fatal(err)
	}
	var received Headers
	if err := jsoncodec.Unmarshal([]byte(reply.Value), &received); err != nil {
		t.Fatal(err)
	}
	if received.FromService != "profile" {
		t.Fatalf("from_service = %q, want the immediate caller", received.FromService)
	}
	if received.ReqID != "req-local" {
		t.Fatalf("req_id = %q", received.ReqID)
	}
}

func TestInvalidCallID(t *testing.T) {
	for _, value := range []string{"invalid", "-1", "18446744073709551616"} {
		wire := lrpcctx.NewContext(context.Background())
		wire.Header.Store(HeaderCallID, value)
		if err := readHeaders(wire); err == nil {
			t.Errorf("accepted call_id %q", value)
		}
	}
}
