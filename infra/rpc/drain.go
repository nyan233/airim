package rpc

import (
	"context"
	"reflect"
	"strconv"
	"sync"
	"time"

	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"github.com/nyan233/littlerpc/core/middle/plugin"
	rpcerror "github.com/nyan233/littlerpc/core/protocol/error"
	"github.com/nyan233/littlerpc/core/protocol/message"
)

type drain struct {
	plugin.AbstractServer
	mu      sync.Mutex
	active  int
	closing bool
	closed  chan struct{}
}

type activeCall struct{}

func newDrain() *drain { return &drain{closed: make(chan struct{})} }

func (d *drain) Call4S(pctx *lrpcctx.Context, args []reflect.Value, incoming rpcerror.LErrorDesc) rpcerror.LErrorDesc {
	if incoming != nil {
		return nil
	}
	call := args[0].Interface().(*lrpcctx.Context)
	if err := readIdentity(call, pctx.ServiceName); err != nil {
		return rpcerror.LNewStdError(rpcerror.ServerError, err.Error())
	}
	if err := readHeaders(call); err != nil {
		return rpcerror.LNewStdError(rpcerror.ServerError, err.Error())
	}
	d.mu.Lock()
	if d.closing {
		d.mu.Unlock()
		return rpcerror.LNewStdError(rpcerror.ServerError, "RPC server is shutting down")
	}
	d.active++
	d.mu.Unlock()

	cancel := func() {}
	if raw := call.Header.Load(deadlineHeader); raw != "" {
		if unixNano, err := strconv.ParseInt(raw, 10, 64); err == nil {
			call.OriginCtx, cancel = context.WithDeadline(call.OriginCtx, time.Unix(0, unixNano))
		}
	}
	pctx.SetValue(activeCall{}, cancel)
	return nil
}

func (d *drain) AfterCall4S(ctx *lrpcctx.Context, _, _ []reflect.Value, err rpcerror.LErrorDesc) rpcerror.LErrorDesc {
	if err != nil {
		d.complete(ctx)
	}
	return nil
}

func (d *drain) Send4S(ctx *lrpcctx.Context, _ *message.Message, err rpcerror.LErrorDesc) rpcerror.LErrorDesc {
	if err != nil {
		d.complete(ctx)
	}
	return nil
}

func (d *drain) AfterSend4S(ctx *lrpcctx.Context, _ *message.Message, _ rpcerror.LErrorDesc) rpcerror.LErrorDesc {
	d.complete(ctx)
	return nil
}

func (d *drain) complete(ctx *lrpcctx.Context) {
	cancel, ok := ctx.Value(activeCall{}).(func())
	if !ok {
		return
	}
	ctx.SetValue(activeCall{}, nil)
	cancel()
	d.mu.Lock()
	defer d.mu.Unlock()
	d.active--
	if d.closing && d.active == 0 {
		close(d.closed)
	}
}

func (d *drain) wait(limit time.Duration) {
	d.mu.Lock()
	d.closing = true
	if d.active == 0 {
		close(d.closed)
	}
	d.mu.Unlock()
	timer := time.NewTimer(limit)
	defer timer.Stop()
	select {
	case <-d.closed:
	case <-timer.C:
	}
}
