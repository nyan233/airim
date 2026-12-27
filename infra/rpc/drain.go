package rpc

import (
	"context"
	"io"
	"reflect"
	"strconv"
	"sync"
	"time"

	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"github.com/nyan233/littlerpc/core/middle/plugin"
	rpcerror "github.com/nyan233/littlerpc/core/protocol/error"
	"github.com/nyan233/littlerpc/core/protocol/message"
	"github.com/nyan233/littlerpc/core/stream"
)

type drain struct {
	plugin.AbstractServer
	mu      sync.Mutex
	active  int
	closing bool
	closed  chan struct{}
	server  context.Context
}

type activeCall struct{}
type streamDrain struct{}

func newDrain(ctx context.Context) *drain {
	return &drain{server: ctx, closed: make(chan struct{})}
}

// Generated server streams have (ctx, sender, req). Keep per-stream state
// on this fresh context, not on a pooled plugin context that can be reused
// without an AfterCall4S callback if the peer cancels during the handshake.
func serverStreamContext(args []reflect.Value) *lrpcctx.Context {
	if len(args) != 3 {
		return nil
	}
	if _, ok := args[1].Interface().(io.Closer); !ok {
		return nil
	}
	return args[0].Interface().(*lrpcctx.Context)
}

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
	// LittleRPC can abandon an OPEN after Call4S without calling AfterCall4S
	// or sending a reply. Count only streams that actually enter the handler.
	if serverStreamContext(args) != nil {
		call.SetValue(streamDrain{}, d)
		return nil
	}
	if !d.begin() {
		return rpcerror.LNewStdError(rpcerror.ServerError, "RPC server is shutting down")
	}
	pctx.SetValue(activeCall{}, applyDeadline(call))
	return nil
}

func applyDeadline(call *lrpcctx.Context) func() {
	if raw := call.Header.Load(deadlineHeader); raw != "" {
		if unixNano, err := strconv.ParseInt(raw, 10, 64); err == nil {
			var cancel context.CancelFunc
			call.OriginCtx, cancel = context.WithDeadline(call.OriginCtx, time.Unix(0, unixNano))
			return cancel
		}
	}
	return func() {}
}

// ServeStream bridges a generated handler to the service implementation.
// Cancellation can suppress the terminal reply, so finish in the handler.
func ServeStream[Req, Resp any](ctx *lrpcctx.Context, out *stream.Sender[Resp], req *Req, handle func(context.Context, *Req, func(*Resp) error) error) error {
	d := ctx.Value(streamDrain{}).(*drain)
	if !d.begin() {
		return nil // A watcher reconnects on EOF.
	}
	defer d.end()
	cancelDeadline := applyDeadline(ctx)
	defer cancelDeadline()
	run, cancel := context.WithCancel(ctx.OriginCtx)
	ctx.OriginCtx = run
	defer cancel()
	stop := context.AfterFunc(d.server, cancel)
	defer stop()
	return handle(ctx, req, out.Send)
}

func (d *drain) begin() bool {
	d.mu.Lock()
	defer d.mu.Unlock()
	if d.closing {
		return false
	}
	d.active++
	return true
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
	d.end()
}

func (d *drain) end() {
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
