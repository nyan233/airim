package main

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"strings"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	mqclient "github.com/nyan233/airim/infra/service/mq/client"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protoreflect"
)

func main() {
	rpc.Main("mqctl", func(ctx context.Context) error {
		err := run(ctx, os.Args[1:], os.Stdout, os.Stderr)
		if errors.Is(err, flag.ErrHelp) {
			return nil
		}
		return err
	})
}
func run(ctx context.Context, args []string, out, stderr io.Writer) error {
	flags := flag.NewFlagSet("mqctl", flag.ContinueOnError)
	flags.SetOutput(stderr)
	addr := flags.String("addr", "", "MQ address; empty uses nameserver")
	file := flags.String("file", "", "JSON request file; '-' reads stdin")
	data := flags.String("data", "{}", "JSON request (use -file for large requests)")
	timeout := flags.Duration("timeout", 10*time.Second, "RPC timeout")
	flags.Usage = func() {
		fmt.Fprintln(stderr, "Usage: mqctl [-addr HOST:PORT] [-file request.json | -data JSON] METHOD\nAliases: topic create|get|list|update|delete; subscription create|get|list|update|delete; stats topic|subscription; message get|list; delivery get|list; pause publish|delivery; resume publish|delivery; retry; replay; operation get|list; node get|list|drain; ready; publish; publish-batch\nAll flags precede the command. Caller permissions use the shared infra RPC perm plugin.")
	}
	if err := flags.Parse(args); err != nil {
		return err
	}
	method := strings.Join(flags.Args(), " ")
	if method == "" {
		flags.Usage()
		return flag.ErrHelp
	}
	aliases := map[string]string{"topic create": "CreateTopic", "topic get": "GetTopic", "topic list": "ListTopics", "topic update": "UpdateTopic", "topic delete": "DeleteTopic", "subscription create": "CreateSubscription", "subscription get": "GetSubscription", "subscription list": "ListSubscriptions", "subscription update": "UpdateSubscription", "subscription delete": "DeleteSubscription", "stats topic": "GetTopicStats", "stats subscription": "GetSubscriptionStats", "message get": "GetMessage", "message list": "ListMessages", "delivery get": "GetDelivery", "delivery list": "ListDeliveries", "pause publish": "PausePublish", "resume publish": "ResumePublish", "pause delivery": "PauseDelivery", "resume delivery": "ResumeDelivery", "retry": "RetryDelivery", "replay": "CreateReplay", "operation get": "GetOperation", "operation list": "ListOperations", "node get": "GetNodeStatus", "node list": "ListNodes", "node drain": "DrainNode", "ready": "GetNodeStatus", "publish": "Publish", "publish-batch": "PublishBatch"}
	ready := method == "ready"
	if alias, ok := aliases[method]; ok {
		method = alias
	}
	var request, response proto.Message
	switch method {
	case "Publish":
		request = new(pb.PublishRequest)
		response = new(pb.PublishResponse)
	case "PublishBatch":
		request = new(pb.PublishBatchRequest)
		response = new(pb.PublishBatchResponse)
	default:
		descriptor := pb.File_infra_mq_api_proto.Services().ByName("mq").Methods().ByName(protoreflect.Name(method))
		if descriptor == nil {
			return fmt.Errorf("unknown MQ method %q", method)
		}
		request = new(pb.AdminRequest)
		response = new(pb.AdminResponse)
	}
	body := []byte(*data)
	if *file != "" {
		var err error
		if *file == "-" {
			body, err = io.ReadAll(io.LimitReader(os.Stdin, 5<<20))
		} else {
			body, err = os.ReadFile(*file)
		}
		if err != nil {
			return err
		}
	}
	if len(body) > 4<<20 {
		return errors.New("request exceeds 4 MiB")
	}
	if err := jjs.Unmarshal(body, request); err != nil {
		return err
	}
	id := make([]byte, 16)
	if _, err := rand.Read(id); err != nil {
		return err
	}
	ctx = rpc.WithHeaders(ctx, rpc.Headers{ReqID: hex.EncodeToString(id)})
	ctx, cancel := context.WithTimeout(ctx, *timeout)
	defer cancel()
	if err := mqclient.NewClient(*addr).Call(ctx, method, request, response); err != nil {
		return err
	}
	var batchErr error
	if batch, ok := response.(*pb.PublishBatchResponse); ok {
		for _, result := range batch.Results {
			batchErr = errors.Join(batchErr, result.RPCError())
		}
	}
	if ready {
		reply := response.(*pb.AdminResponse)
		if len(reply.Nodes) != 1 || !reply.Nodes[0].Ready {
			return errors.New("MQ is not registered and ready")
		}
	}
	encoded, err := jjs.Marshal(response)
	if err != nil {
		return err
	}
	_, err = out.Write(append(encoded, '\n'))
	return errors.Join(err, batchErr)
}
