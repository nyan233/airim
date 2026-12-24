// Command echo registers a synthetic business method in an isolated gateway
// benchmark. Never point its catalog or session store at a live installation.
package main

import (
	"bufio"
	"context"
	"errors"
	"flag"
	"fmt"
	"os"
	"time"

	"github.com/nyan233/airim/infra/pb/options"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/session"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

type fixture struct{}
type methods struct{}

func (fixture) RPCHandler() any { return &methods{} }

func (fixture) GatewayMetadata() *options.ServiceMetadata {
	return &options.ServiceMetadata{
		Service: "bench", Kind: options.ServiceKind_SERVICE_KIND_BIZ,
		Methods: []*options.MethodMetadata{{
			Name: "Echo", Visibility: options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL,
			RatePerSecond: 1000, Burst: 1000,
		}},
	}
}

func (*methods) Echo(ctx *lrpcctx.Context, req *wrapperspb.StringValue) (*wrapperspb.StringValue, error) {
	id, ok := rpc.IdentityFromContext(ctx)
	if !ok || id.Type != "user" || len(req.GetValue()) < 8 || req.Value[:8] != id.Key ||
		id.RBACKey != "bench:"+id.Key || rpc.HeadersFromContext(ctx).FromService != "gateway" {
		return nil, errors.New("unexpected benchmark identity")
	}
	return req, nil
}

func seed(ctx context.Context, count int, path string) error {
	c, err := session.Open()
	if err != nil {
		return err
	}
	defer c.Close()
	f, err := os.OpenFile(path, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if err != nil {
		return err
	}
	defer f.Close()
	out := bufio.NewWriter(f)
	for i := range count {
		key := fmt.Sprintf("%08d", i)
		token, err := session.Set(ctx, c, &session.Session{
			Type: "user", Key: key, RbacKey: "bench:" + key, DeviceId: key, Role: "user",
		}, time.Hour)
		if err != nil {
			return err
		}
		if _, err := fmt.Fprintln(out, token); err != nil {
			return err
		}
	}
	return out.Flush()
}

func main() {
	n := flag.Int("seed", 0, "create this many isolated sessions and exit")
	path := flag.String("out", "", "new private session file for -seed")
	flag.Parse()
	rpc.Main("bench", func(ctx context.Context) error {
		if *n > 0 {
			return seed(ctx, *n, *path)
		}
		if err := rpc.CheckIdentityKey(); err != nil {
			return err
		}
		return rpc.Serve(ctx, "bench", fixture{})
	})
}
