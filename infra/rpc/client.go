package rpc

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"strconv"
	"sync"
	"sync/atomic"
	"time"

	nameserverpb "github.com/nyan233/airim/infra/service/nameserver/client/pb"
	"github.com/nyan233/littlerpc/core/client"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"github.com/nyan233/littlerpc/core/common/logger"
	"github.com/nyan233/littlerpc/core/middle/codec"
	"github.com/nyan233/littlerpc/core/middle/ns"
	"google.golang.org/protobuf/proto"
)

const (
	defaultCallTimeout = 5 * time.Second
	deadlineHeader     = "airim-deadline"
)

var (
	ErrNoNodes  = errors.New("no service node available")
	nodeCounter atomic.Uint64
	pbClient    = sync.OnceValues(func() (*client.Client, error) { return newClient("pb") })
	jsonClient  = sync.OnceValues(func() (*client.Client, error) { return newClient("json") })
)

func newClient(scheme string) (*client.Client, error) {
	return client.New(client.WithCodec(scheme), client.WithCustomLogger(logger.NilLogger{}),
		client.WithNsStorage(ns.NewFixedStorage(nil)), client.WithNsSchemeRandom())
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
	var err error
	addr, err = resolveAddress(ctx, addr, service)
	if err != nil {
		return err
	}
	reply := resp.ProtoReflect().New().Interface()
	if err := post(ctx, addr, service, method, scheme, proto.Clone(req), reply); err != nil {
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
	var err error
	addr, err = resolveAddress(ctx, addr, service)
	if err != nil {
		return nil, err
	}
	var reply rawJSON
	if err := post(ctx, addr, service, method, "json", rawJSON(bytes.Clone(body)), &reply); err != nil {
		return nil, err
	}
	return []byte(reply), nil
}

func callContext(ctx context.Context) (context.Context, context.CancelFunc) {
	if _, ok := ctx.Deadline(); ok {
		return context.WithCancel(ctx)
	}
	return context.WithTimeout(ctx, defaultCallTimeout)
}

func post(ctx context.Context, addr, service, method, scheme string, req, resp any) error {
	if ctx.Err() != nil {
		return ctx.Err()
	}
	cf := pbClient
	if scheme == "json" {
		cf = jsonClient
	}
	c, err := cf()
	if err != nil {
		return err
	}
	wireCtx := lrpcctx.NewContext(ctx)
	writeHeaders(ctx, wireCtx)
	if deadline, ok := ctx.Deadline(); ok {
		wireCtx.Header.Store(deadlineHeader, strconv.FormatInt(deadline.UnixNano(), 10))
	}
	done := make(chan error, 1)
	go func() {
		done <- c.Post(service+"."+method, []client.CallOption{client.WithAddr(addr), client.WithCallCodec(scheme)}, wireCtx, req, resp)
	}()
	select {
	case err := <-done:
		if err != nil && ctx.Err() != nil {
			return ctx.Err()
		}
		return err
	case <-ctx.Done():
		return ctx.Err()
	}
}

func resolveAddress(ctx context.Context, addr, service string) (string, error) {
	if addr != "" {
		return addr, nil
	}
	if service == "metakv" || service == "nameserver" {
		return Addr(service, "rpc")
	}
	bootstrap, err := Addr("nameserver", "rpc")
	if err != nil {
		return "", err
	}
	var reply nameserverpb.DiscoverResponse
	if err := post(ctx, bootstrap, "nameserver", "Discover", "pb", &nameserverpb.DiscoverRequest{Service: service}, &reply); err != nil {
		return "", &DiscoveryError{Service: service, Cause: err}
	}
	if len(reply.Nodes) == 0 {
		return "", fmt.Errorf("%w for %s", ErrNoNodes, service)
	}
	index := (nodeCounter.Add(1) - 1) % uint64(len(reply.Nodes))
	return reply.Nodes[index].Address, nil
}
