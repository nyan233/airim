package rpc

import (
	"context"
	"errors"
	"fmt"
	"math/rand/v2"
	"strconv"
	"sync"
	"time"

	"github.com/nyan233/littlerpc/core/client"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"github.com/nyan233/littlerpc/core/common/logger"
	"github.com/nyan233/littlerpc/core/middle/codec"
	"google.golang.org/protobuf/proto"
)

const (
	defaultCallTimeout = 5 * time.Second
	deadlineHeader     = "airim-deadline"
)

var (
	ErrNoNodes = errors.New("no service node available")
	pbClient   = sync.OnceValues(func() (*client.Client, error) { return newClient("pb") })
	jsonClient = sync.OnceValues(func() (*client.Client, error) { return newClient("json") })
)

func newClient(scheme string) (*client.Client, error) {
	return client.New(client.WithCodec(scheme), client.WithCustomLogger(logger.NilLogger{}),
		client.WithNsStorage(discovery), client.WithNsSchemeRandom())
}

func Call(ctx context.Context, addr, service, method string, req, resp proto.Message) error {
	return CallWithCodec(ctx, addr, service, method, req, resp, "pb")
}

func CallWithCodec(ctx context.Context, addr, service, method string, req, resp proto.Message, scheme string) error {
	if scheme == "" {
		scheme = "pb"
	}
	if codec.Get(scheme) == nil {
		return fmt.Errorf("unregistered RPC codec %q", scheme)
	}
	if req == nil || resp == nil || !req.ProtoReflect().IsValid() || !resp.ProtoReflect().IsValid() {
		return errors.New("RPC request and response must be non-nil protobuf messages")
	}
	ctx, cancel := callContext(ctx)
	defer cancel()
	call, err := prepareCall(ctx, addr, service, method, scheme, req)
	if err != nil {
		return err
	}
	reply := resp.ProtoReflect().New().Interface()
	if err := call.client.Post(call.method, call.opts, call.wire, req, reply); err != nil {
		return err
	}
	proto.Reset(resp)
	proto.Merge(resp, reply)
	if result, ok := resp.(interface{ RPCError() error }); ok {
		return result.RPCError()
	}
	return nil
}

// CallJSON forwards one already encoded JSON argument and returns the encoded
// response directly, preserving integer precision and object representation.
func CallJSON(ctx context.Context, addr, service, method string, body []byte) ([]byte, error) {
	ctx, cancel := callContext(ctx)
	defer cancel()
	call, err := prepareCall(ctx, addr, service, method, "json", body)
	if err != nil {
		return nil, err
	}
	return call.client.PostWithBytes(call.method, call.opts, call.wire, body)
}

func callContext(ctx context.Context) (context.Context, context.CancelFunc) {
	if _, ok := ctx.Deadline(); ok {
		return context.WithCancel(ctx)
	}
	return context.WithTimeout(ctx, defaultCallTimeout)
}

type outboundCall struct {
	client *client.Client
	method string
	opts   []client.CallOption
	wire   *lrpcctx.Context
}

// LittleRPC v0.5.1 observes cancellation during dialing and while waiting for
// a reply. Both entry points can now borrow the request until the call returns.
func prepareCall(ctx context.Context, addr, service, method, scheme string, req any) (outboundCall, error) {
	if ctx.Err() != nil {
		return outboundCall{}, ctx.Err()
	}
	cf := pbClient
	if scheme == "json" {
		cf = jsonClient
	}
	c, err := cf()
	if err != nil {
		return outboundCall{}, err
	}
	opts := []client.CallOption{client.WithCallCodec(scheme)}
	if addr == "" {
		addr, err = discovery.callAddress(ctx, service)
		if err != nil {
			return outboundCall{}, &DiscoveryError{Service: service, Cause: err}
		}
	}
	if addr != "" {
		opts = append(opts, client.WithAddr(addr))
	}
	wireCtx := lrpcctx.NewContext(ctx)
	writeHeaders(ctx, wireCtx)
	if deadline, ok := ctx.Deadline(); ok {
		wireCtx.Header.Store(deadlineHeader, strconv.FormatInt(deadline.UnixNano(), 10))
	}
	fullMethod := service + "." + method
	if err := writeIdentity(ctx, wireCtx, fullMethod, req); err != nil {
		return outboundCall{}, err
	}
	return outboundCall{client: c, method: fullMethod, opts: opts, wire: wireCtx}, nil
}

// The pinned littlerpc's ns cache writes with LoadOrStore, so its update
// callback cannot replace a service's first list. Leave the first selection
// to WithNsSchemeRandom. After membership changes choose from the latest
// snapshot here and keep the same connection pool.
func (s *dnsStorage) callAddress(ctx context.Context, service string) (string, error) {
	e, err := s.lookup(ctx, service)
	if err != nil {
		return "", err
	}
	v := e.current.Load()
	if v.err != nil {
		return "", v.err
	}
	if v.version == 1 {
		return "", nil
	}
	return v.nodes[rand.IntN(len(v.nodes))].Addr, nil
}
