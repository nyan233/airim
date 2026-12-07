package main

import (
	"context"
	"flag"
	"fmt"
	"os"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
)

func main() {
	addr := flag.String("addr", "", "MQTT control RPC address; empty uses discovery")
	flag.Parse()
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	ctx = rpc.WithHeaders(ctx, rpc.Headers{FromService: "mqttcheck"})
	res, err := client.NewClient(*addr).GetNodeStatus(ctx, &pb.NodeStatusRequest{})
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	if !res.Ready {
		fmt.Fprintln(os.Stderr, "MQTT is not ready")
		os.Exit(1)
	}
}
