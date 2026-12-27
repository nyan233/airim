package main

import (
	"context"
	"errors"
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	metaclient "github.com/nyan233/airim/infra/service/metakv/client"
	mqclient "github.com/nyan233/airim/infra/service/mq/client"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
	jjs "github.com/nyan233/jjs-go"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/proto"
)

type smokeConsumer struct {
	mu         sync.Mutex
	calls      []string
	batchCalls []string
	failures   []string
}

func (c *smokeConsumer) Handle(ctx *lrpcctx.Context, req *pb.DeliveryRequest) (*pb.DeliveryResponse, error) {
	c.mu.Lock()
	defer c.mu.Unlock()
	c.calls = append(c.calls, req.Message.EventId)
	incoming := rpc.HeadersFromContext(ctx)
	var parent string
	for _, h := range req.Message.Headers {
		if h.Key == "call_id" {
			parent = h.Value
		}
	}
	headers := map[string]string{}
	for _, h := range rpc.SnapshotHeaders(ctx) {
		headers[h.Key] = h.Value
	}
	if incoming.ReqID != "smoke-root" || incoming.FromService != "mq" || fmt.Sprint(incoming.CallFromID) != parent || incoming.CallID == incoming.CallFromID || headers["future-header"] != "smoke-value" {
		c.failures = append(c.failures, fmt.Sprintf("broken chain: %+v headers=%v", incoming, headers))
	}
	if req.Message.EventId == "A" && req.Attempt == 1 {
		return &pb.DeliveryResponse{Status: status(pb.ErrorCode_MQ_BUSY, "temporary failure"), Retryable: true}, nil
	}
	return &pb.DeliveryResponse{Status: status(rpcerror.Success, "")}, nil
}

func (c *smokeConsumer) HandleBatch(_ *lrpcctx.Context, req *pb.DeliveryBatchRequest) (*pb.DeliveryBatchResponse, error) {
	c.mu.Lock()
	defer c.mu.Unlock()
	reply := &pb.DeliveryBatchResponse{Status: status(rpcerror.Success, "")}
	for _, item := range req.Items {
		c.batchCalls = append(c.batchCalls, item.Message.EventId)
		reply.Results = append(reply.Results, &pb.DeliveryResponse{Status: status(rpcerror.Success, "")})
	}
	return reply, nil
}

type smokeProcess struct {
	cmd      *exec.Cmd
	output   smokeOutput
	done     chan error
	finished chan struct{}
}
type smokeOutput struct {
	mu   sync.Mutex
	data []byte
}

func (b *smokeOutput) Write(p []byte) (int, error) {
	b.mu.Lock()
	defer b.mu.Unlock()
	b.data = append(b.data, p...)
	if len(b.data) > 64<<10 {
		b.data = append([]byte(nil), b.data[len(b.data)-(64<<10):]...)
	}
	return len(p), nil
}
func (b *smokeOutput) String() string { b.mu.Lock(); defer b.mu.Unlock(); return string(b.data) }

func startSmoke(t *testing.T, ctx context.Context, exe string, env []string) *smokeProcess {
	t.Helper()
	p := &smokeProcess{cmd: exec.CommandContext(ctx, exe), done: make(chan error, 1), finished: make(chan struct{})}
	p.cmd.Env = env
	p.cmd.Stdout = &p.output
	p.cmd.Stderr = &p.output
	if err := p.cmd.Start(); err != nil {
		t.Fatal(err)
	}
	go func() { p.done <- p.cmd.Wait(); close(p.finished) }()
	t.Cleanup(func() {
		if p.cmd.Process != nil {
			_ = p.cmd.Process.Kill()
		}
		<-p.finished
	})
	return p
}
func envWith(base []string, values map[string]string) []string {
	result := append([]string(nil), base...)
	for key, value := range values {
		result = append(result, key+"="+value)
	}
	return result
}
func freePort(t *testing.T) int {
	t.Helper()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	port := listener.Addr().(*net.TCPAddr).Port
	listener.Close()
	return port
}

// Opt in because this builds and starts the real metakv and MQ
// executables. No Docker daemon, external broker or mocked discovery is used.
func TestProcessDiscoveryDeliveryRestartAndCLI(t *testing.T) {
	if os.Getenv("AIRIM_MQ_INTEGRATION") != "1" {
		t.Skip("set AIRIM_MQ_INTEGRATION=1 for process integration")
	}
	ctx, cancel := context.WithTimeout(context.Background(), 90*time.Second)
	defer cancel()
	dir := t.TempDir()
	bin := filepath.Join(dir, "bin")
	if err := os.Mkdir(bin, 0700); err != nil {
		t.Fatal(err)
	}
	root, err := filepath.Abs(filepath.Join("..", ".."))
	if err != nil {
		t.Fatal(err)
	}
	build := exec.CommandContext(ctx, "go", "build", "-buildvcs=false", "-o", bin+string(os.PathSeparator), "./service/metakv", "./service/mq", "./cmd/mqctl")
	build.Dir = root
	if output, err := build.CombinedOutput(); err != nil {
		t.Fatalf("build: %v\n%s", err, output)
	}
	ext := ""
	if runtime.GOOS == "windows" {
		ext = ".exe"
	}
	ports := map[string]int{}
	var services []rpc.Service
	for _, name := range []string{"metakv", "mq", "mqconsumer"} {
		port := freePort(t)
		ports[name] = port
		services = append(services, rpc.Service{Service: name, Ports: []rpc.ServicePort{{Kind: "rpc", Port: port}}})
	}
	registry := filepath.Join(dir, "services.json")
	encoded, _ := jjs.Marshal(services)
	if err = os.WriteFile(registry, encoded, 0600); err != nil {
		t.Fatal(err)
	}
	for key, value := range map[string]string{"AIRIM_SERVICES_FILE": registry, "AIRIM_METAKV_HOST": "127.0.0.1", "AIRIM_MQCONSUMER_HOST": "127.0.0.1", "AIRIM_MQ_HOST": "127.0.0.1", "AIRIM_ADVERTISE_HOST": "127.0.0.1", "AIRIM_BIND_HOST": "127.0.0.1", "AIRIM_RPC_DENY_FROM_SERVICE": "", "AIRIM_LOG_LEVEL": "warn", "AIRIM_RPC_LOG_REQ_MAX_BYTES": "0", "AIRIM_RPC_LOG_RSP_MAX_BYTES": "0"} {
		t.Setenv(key, value)
	}
	base := os.Environ()
	meta := startSmoke(t, ctx, filepath.Join(bin, "metakv"+ext), envWith(base, map[string]string{"AIRIM_DATA_DIR": filepath.Join(dir, "metakv"), "AIRIM_NODE_ID": "metakv-smoke"}))
	defer func() {
		if t.Failed() {
			t.Logf("metakv:\n%s", meta.output.String())
		}
	}()
	waitFor(t, func() bool {
		poll, cancel := context.WithTimeout(ctx, 200*time.Millisecond)
		defer cancel()
		nodes, err := rpc.Discover(poll, "metakv")
		return err == nil && len(nodes) == 1
	})
	consumer := new(smokeConsumer)
	consumerCtx, stopConsumer := context.WithCancel(ctx)
	consumerDone := make(chan error, 1)
	go func() { consumerDone <- rpc.Serve(consumerCtx, "mqconsumer", consumer) }()
	defer func() { stopConsumer(); <-consumerDone }()
	waitFor(t, func() bool {
		reply, err := rpc.Discover(ctx, "mqconsumer")
		return err == nil && len(reply) == 1
	})
	mqEnv := envWith(base, map[string]string{"AIRIM_DATA_DIR": filepath.Join(dir, "mq"), "AIRIM_NODE_ID": "mq-smoke"})
	broker := startSmoke(t, ctx, filepath.Join(bin, "mq"+ext), mqEnv)
	defer func() {
		if t.Failed() {
			t.Logf("MQ:\n%s", broker.output.String())
		}
	}()
	client := mqclient.NewClient("")
	waitReady := func() {
		deadline := time.Now().Add(12 * time.Second)
		var lastErr error
		for time.Now().Before(deadline) {
			poll, cancel := context.WithTimeout(ctx, 200*time.Millisecond)
			reply, err := client.GetNodeStatus(poll, &pb.AdminRequest{})
			cancel()
			lastErr = err
			if err == nil && len(reply.Nodes) == 1 && reply.Nodes[0].Ready {
				return
			}
			select {
			case exitErr := <-broker.done:
				t.Fatalf("MQ exited before readiness: %v\n%s", exitErr, broker.output.String())
			default:
			}
			time.Sleep(25 * time.Millisecond)
		}
		t.Fatalf("MQ not ready: %v\n%s", lastErr, broker.output.String())
	}
	waitReady()
	// Wait for MQ to open its catalog watch before changing the catalog.
	metaAddr := fmt.Sprintf("127.0.0.1:%d", ports["metakv"])
	waitFor(t, func() bool {
		data, err := rpc.FetchMetrics(ctx, metaAddr)
		return err == nil && strings.Contains(string(data), "airim_metakv_active_watches 1\n")
	})
	publishCtx, err := rpc.RestoreHeaders(ctx, []rpc.HeaderValue{{Key: "req_id", Value: "smoke-root"}, {Key: "call_id", Value: "101"}, {Key: "from_service", Value: "publisher"}, {Key: "future-header", Value: "smoke-value"}})
	if err != nil {
		t.Fatal(err)
	}
	_, err = client.CreateTopic(publishCtx, &pb.AdminRequest{TopicConfig: &pb.Topic{Name: "events", Partitions: 1, Mode: pb.DeliveryMode_ORDERED, MaxInflightPerPartition: 1, MaxBytes: 4 << 20}, OperationId: "create-topic", Reason: "smoke test"})
	if err != nil {
		t.Fatal(err)
	}
	_, err = client.CreateSubscription(publishCtx, &pb.AdminRequest{SubscriptionConfig: &pb.Subscription{Id: "business", Topic: "events", TargetService: "mqconsumer", TargetMethod: "Handle", TimeoutMs: 1000, RetryIntervalMs: 10}, OperationId: "create-sub", Reason: "smoke test"})
	if err != nil {
		t.Fatal(err)
	}
	// Write outside the broker so only its metakv watch can install this target.
	store := &metaStore{client: metaclient.NewClient("")}
	catalog, version, err := store.Load(ctx)
	if err != nil {
		t.Fatal(err)
	}
	catalog.Subscriptions = append(catalog.Subscriptions, &pb.Subscription{
		Id: "batch", Topic: "events", TargetService: "mqconsumer", TargetMethod: "HandleBatch",
		BatchSize: 2, TimeoutMs: 1000, RetryIntervalMs: 10, Version: 1,
	})
	if _, err = store.Save(ctx, catalog, version); err != nil {
		t.Fatal(err)
	}
	waitFor(t, func() bool {
		reply, err := client.GetSubscription(ctx, &pb.AdminRequest{SubscriptionId: "batch"})
		return err == nil && len(reply.Subscriptions) == 1 && reply.Subscriptions[0].TargetMethod == "HandleBatch"
	})
	for _, id := range []string{"A", "B"} {
		publisher := client
		if id == "A" {
			publisher = mqclient.NewClient("", mqclient.WithCodec("json"))
		}
		if _, err = publisher.Publish(publishCtx, &pb.PublishRequest{Message: &pb.Message{EventId: id, Topic: "events"}}); err != nil {
			t.Fatal(err)
		}
	}
	for _, id := range []string{"business", "batch"} {
		waitFor(t, func() bool {
			reply, err := client.GetSubscriptionStats(publishCtx, &pb.AdminRequest{SubscriptionId: id})
			return err == nil && len(reply.Partitions) == 1 && reply.Partitions[0].Pending == 0 && reply.Partitions[0].HasCompleted
		})
	}
	consumer.mu.Lock()
	calls := append([]string(nil), consumer.calls...)
	batchCalls := append([]string(nil), consumer.batchCalls...)
	failures := append([]string(nil), consumer.failures...)
	consumer.mu.Unlock()
	if fmt.Sprint(calls) != "[A A B]" || fmt.Sprint(batchCalls) != "[A B]" || len(failures) != 0 {
		t.Fatalf("delivery order or headers: calls=%v batch=%v failures=%v", calls, batchCalls, failures)
	}
	// Every RPC, including readiness and administration, shares the infra perm
	// plugin. The empty environment deny list above cannot disable MQ's gateway
	// restriction. Internal clients and the CLI need no separate credential.
	gatewayCtx := rpc.WithHeaders(ctx, rpc.Headers{FromService: "gateway"})
	methods := pb.File_infra_mq_api_proto.Services().ByName("mq").Methods()
	for i := 0; i < methods.Len(); i++ {
		method := string(methods.Get(i).Name())
		var request, response proto.Message
		switch method {
		case "Publish":
			request = new(pb.PublishRequest)
			response = new(pb.PublishResponse)
		case "PublishBatch":
			request = new(pb.PublishBatchRequest)
			response = new(pb.PublishBatchResponse)
		default:
			request = new(pb.AdminRequest)
			response = new(pb.AdminResponse)
		}
		if err := client.Call(gatewayCtx, method, request, response); err == nil || !strings.Contains(err.Error(), "not allowed") {
			t.Fatalf("gateway reached %s: %v", method, err)
		}
	}
	if _, err = client.ListTopics(ctx, &pb.AdminRequest{}); err != nil {
		t.Fatalf("internal admin call without credential: %v", err)
	}
	_, err = client.CreateTopic(publishCtx, &pb.AdminRequest{TopicConfig: &pb.Topic{Name: "events"}, OperationId: "duplicate-topic", Reason: "verify typed conflict"})
	var remote *rpc.RemoteError
	if !errors.As(err, &remote) || remote.Source != "mq" || remote.Code != int32(pb.ErrorCode_MQ_VERSION_CONFLICT) {
		t.Fatalf("typed remote error lost: %v", err)
	}
	node, _ := client.GetNodeStatus(ctx, &pb.AdminRequest{})
	epoch := node.Nodes[0].OwnerEpoch
	stop := func(p *smokeProcess, id string, currentEpoch uint64) {
		t.Helper()
		_, err := client.DrainNode(publishCtx, &pb.AdminRequest{NodeId: "mq-smoke", ExpectedVersion: currentEpoch, OperationId: id, Reason: "restart smoke test"})
		if err != nil {
			t.Fatal(err)
		}
		select {
		case err := <-p.done:
			if err != nil {
				t.Fatalf("MQ stopped: %v\n%s", err, p.output.String())
			}
		case <-ctx.Done():
			t.Fatal("MQ did not drain")
		}
	}
	stop(broker, "drain-one", epoch)
	// The stream's RPC completion counter is recorded when the broker drains.
	waitFor(t, func() bool {
		data, err := rpc.FetchMetrics(ctx, metaAddr)
		return err == nil && strings.Contains(string(data), "airim_metakv_active_watches 0\n") &&
			strings.Contains(string(data), `airim_rpc_requests_total{method="metakv.WatchStream",`) &&
			!strings.Contains(string(data), `airim_rpc_requests_total{method="metakv.Watch",`)
	})
	broker = startSmoke(t, ctx, filepath.Join(bin, "mq"+ext), mqEnv)
	waitReady()
	duplicate, err := client.Publish(publishCtx, &pb.PublishRequest{Message: &pb.Message{EventId: "A", Topic: "events"}})
	if err != nil || !duplicate.Duplicate {
		t.Fatalf("publish idempotency lost on restart: %v %v", duplicate, err)
	}
	cli := exec.CommandContext(ctx, filepath.Join(bin, "mqctl"+ext), "-data", `{"topic":"events"}`, "topic", "get")
	cli.Env = base
	output, err := cli.CombinedOutput()
	if err != nil {
		t.Fatalf("CLI: %v %s", err, output)
	}
	reply := new(pb.AdminResponse)
	if err = jjs.Unmarshal(output, reply); err != nil || len(reply.Topics) != 1 {
		t.Fatalf("CLI response: %s %v", output, err)
	}
	if _, err = client.PauseDelivery(publishCtx, &pb.AdminRequest{SubscriptionId: "business", ExpectedVersion: 1, OperationId: "pause-crash", Reason: "verify crash durability"}); err != nil {
		t.Fatal(err)
	}
	if _, err = client.Publish(publishCtx, &pb.PublishRequest{Message: &pb.Message{EventId: "C", Topic: "events"}}); err != nil {
		t.Fatal(err)
	}
	// Abrupt termination bypasses the normal drain and Close. Accepted messages,
	// configuration and progress must recover from the same data volume.
	if err = broker.cmd.Process.Kill(); err != nil {
		t.Fatal(err)
	}
	<-broker.done
	broker = startSmoke(t, ctx, filepath.Join(bin, "mq"+ext), mqEnv)
	waitReady()
	stored, err := client.GetMessage(publishCtx, &pb.AdminRequest{Topic: "events", Offset: 2})
	if err != nil || len(stored.Messages) != 1 || stored.Messages[0].EventId != "C" {
		t.Fatalf("accepted message lost after crash: %v %v", stored, err)
	}
	if _, err = client.ResumeDelivery(publishCtx, &pb.AdminRequest{SubscriptionId: "business", ExpectedVersion: 2, OperationId: "resume-crash", Reason: "crash recovery verified"}); err != nil {
		t.Fatal(err)
	}
	waitFor(t, func() bool {
		reply, err := client.GetSubscriptionStats(publishCtx, &pb.AdminRequest{SubscriptionId: "business"})
		return err == nil && reply.Partitions[0].Pending == 0
	})
	node, _ = client.GetNodeStatus(ctx, &pb.AdminRequest{})
	if node.Nodes[0].OwnerEpoch <= epoch {
		t.Fatal("owner epoch did not advance")
	}
	stop(broker, "drain-two", node.Nodes[0].OwnerEpoch)
}
