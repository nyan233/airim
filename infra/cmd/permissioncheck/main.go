package main

import (
	"context"
	"flag"
	"fmt"
	"os"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/permission/client"
	"github.com/nyan233/airim/infra/service/permission/client/pb"
)

func main() {
	addr := flag.String("addr", "", "permission RPC address; empty uses discovery")
	flag.Parse()
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	ctx = rpc.WithHeaders(ctx, rpc.Headers{FromService: "permissioncheck"})
	res, err := client.NewClient(*addr).GetNodeStatus(ctx, &pb.NodeStatusRequest{})
	if err == nil && !res.Ready {
		err = fmt.Errorf("permission is not ready")
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
