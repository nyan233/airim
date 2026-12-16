package rpc

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"os"
	"os/signal"
	"runtime"
	"runtime/debug"
	"strconv"
	"sync"
	"sync/atomic"
	"syscall"
	"time"

	"github.com/nyan233/airim/infra/logging"
	"github.com/nyan233/airim/infra/metrics"
	lrpcLogger "github.com/nyan233/littlerpc/core/common/logger"
	"github.com/nyan233/littlerpc/core/common/transport"
	"github.com/nyan233/littlerpc/core/server"
)

const listenNetwork = "airim_tcp"

var pendingListeners sync.Map

type readyServer struct {
	transport.ServerEngine
	transport.EventDriveInter
	ready    chan struct{}
	stopping atomic.Bool
}

func (s *readyServer) Start() error {
	if err := s.ServerEngine.Start(); err != nil {
		return err
	}
	close(s.ready)
	return nil
}

func (s *readyServer) Stop() error {
	s.stopping.Store(true)
	return s.ServerEngine.Stop()
}

func (s *readyServer) OnClose(handle func(transport.ConnAdapter, error)) {
	s.EventDriveInter.OnClose(func(conn transport.ConnAdapter, err error) {
		// nbio's Windows read loop can still be populating the net.OpError
		// when Stop closes the socket. Don't format that object in onClose.
		if runtime.GOOS == "windows" && s.stopping.Load() && err != nil {
			err = net.ErrClosed
		}
		handle(conn, err)
	})
}

type readyBuilder struct{ engine *readyServer }

func (b readyBuilder) Server() transport.ServerEngine             { return b.engine }
func (b readyBuilder) EventDriveInter() transport.EventDriveInter { return b.engine }

func init() {
	transport.Manager.RegisterServerEngine(listenNetwork, func(config transport.NetworkServerConfig) transport.ServerBuilder {
		ready, _ := pendingListeners.Load(config.Addrs[0])
		builder := transport.NewNBioBaseServer("tcp", config)
		return readyBuilder{engine: &readyServer{ServerEngine: builder.Server(), EventDriveInter: builder.EventDriveInter(), ready: ready.(chan struct{})}}
	})
}

// Main configures structured logging for service, runs the service until
// SIGINT or SIGTERM, and reports process failures. Panics are logged with a
// stack trace before the process exits with a non-zero code.
func Main(service string, run func(context.Context) error) {
	localService = service
	if err := logging.Configure(service, os.Getenv("AIRIM_LOG_LEVEL")); err != nil {
		fmt.Fprintln(os.Stderr, "airim:", err)
		os.Exit(1)
	}
	if err := loadRPCLogConfig(); err != nil {
		fmt.Fprintln(os.Stderr, "airim:", err)
		os.Exit(1)
	}
	// littlerpc's default logger writes free-form text to stdout, which would
	// make the container output non-JSON. It is replaced by logging adapter
	// instances where needed.
	lrpcLogger.SetOpenLogger(false)

	defer func() {
		if recovered := recover(); recovered != nil {
			slog.Error("service panicked", "error", fmt.Sprint(recovered), "stack", string(debug.Stack()))
			os.Exit(1)
		}
	}()

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	defer discovery.cancel()
	if err := run(metrics.WithRegistry(ctx)); err != nil && !errors.Is(err, context.Canceled) {
		slog.Error("service exited with error", "error", err)
		os.Exit(1)
	}
}

// Serve publishes the methods on a protocol binding and drains calls on shutdown.
func Serve(ctx context.Context, service string, handler any) error {
	return ServeWithLifecycle(ctx, service, handler, Lifecycle{})
}

// Lifecycle hooks run when the listener is ready and before it drains.
type Lifecycle struct {
	Ready       func()
	BeforeDrain func()
	Drain       func(context.Context) error
}

// requiredDenied adds service-level caller restrictions to the configured perm
// plugin policy, including when the environment deny list is empty.
func ServeWithLifecycle(ctx context.Context, service string, handler any, lifecycle Lifecycle, requiredDenied ...string) error {
	port, err := Port(service, "rpc")
	if err != nil {
		return err
	}
	portText := strconv.Itoa(port)
	bind := net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), portText)
	host := os.Getenv("AIRIM_ADVERTISE_HOST")
	if host == "" {
		host = serviceHost(service)
	}
	address := net.JoinHostPort(host, portText)
	node := os.Getenv("AIRIM_NODE_ID")
	if node == "" {
		node = address
	}
	return serveWithLifecycle(ctx, bind, service, handler, node, lifecycle, requiredDenied...)
}

func serveWithLifecycle(ctx context.Context, bind, service string, handler any, nodeID string, lifecycle Lifecycle, requiredDenied ...string) error {
	if ctx.Err() != nil {
		return nil
	}
	registry := metrics.Registry(ctx)
	if registry == nil {
		registry = metrics.Registry(metrics.WithRegistry(ctx))
	}
	instrumentation := newRPCMetrics()
	if err := registry.Register(instrumentation.calls); err != nil {
		return err
	}
	if err := registry.Register(instrumentation.latency); err != nil {
		return err
	}
	if err := registry.Register(instrumentation.active); err != nil {
		return err
	}
	defer registry.Unregister(instrumentation.calls)
	defer registry.Unregister(instrumentation.latency)
	defer registry.Unregister(instrumentation.active)
	ready := make(chan struct{})
	if _, loaded := pendingListeners.LoadOrStore(bind, ready); loaded {
		return fmt.Errorf("already creating an RPC listener on %s", bind)
	}
	active := newDrain()
	options := []server.Option{
		server.WithNetwork(listenNetwork),
		server.WithAddressServer(bind),
		server.WithExecPoolArgument(64, 512, 2048),
	}
	callerPolicy, err := permissionFromEnv(requiredDenied...)
	if err != nil {
		return err
	}
	// The caller policy must run before the drain plugin: rejected calls never
	// reach the call handler, and drain's in-flight accounting is only completed
	// on the success/error paths after a call was admitted.
	if callerPolicy != nil {
		options = append(options, server.WithPlugin(callerPolicy))
	}
	options = append(options,
		server.WithPlugin(active),
		server.WithPlugin(instrumentation),
		server.WithPlugin(&accessLog{}),
		server.WithLogger(logging.NewLittlerpcLogger()),
	)
	s := server.New(options...)
	pendingListeners.Delete(bind)
	rpcHandler := handler
	if wrapper, ok := handler.(interface{ RPCHandler() any }); ok {
		rpcHandler = wrapper.RPCHandler()
	}
	if err := s.RegisterClass(service, rpcHandler, nil); err != nil {
		return fmt.Errorf("register RPC methods for %s: %w", service, err)
	}
	if err := s.RegisterClass(nodeService, &nodeMethods{service, nodeID}, nil); err != nil {
		return fmt.Errorf("register node identity for %s: %w", service, err)
	}
	if err := s.RegisterClass(metricsService, &prometheusMethods{registry: registry}, nil); err != nil {
		return fmt.Errorf("register metrics RPC for %s: %w", service, err)
	}
	done := make(chan error, 1)
	go func() { done <- s.Service() }()
	select {
	case err := <-done:
		return fmt.Errorf("listen for %s on %s: %w", service, bind, err)
	case <-ready:
	}

	if lifecycle.Ready != nil {
		lifecycle.Ready()
	}
	registerCtx, cancelRegister := context.WithCancel(ctx)
	defer cancelRegister()
	metadataDone := make(chan struct{})
	go func() {
		defer close(metadataDone)
		announceGatewayMetadata(registerCtx, service, nodeID, handler)
	}()

	select {
	case err := <-done:
		return err
	case <-ctx.Done():
	}
	cancelRegister()
	<-metadataDone
	if lifecycle.BeforeDrain != nil {
		lifecycle.BeforeDrain()
	}
	var lifecycleErr error
	if lifecycle.Drain != nil {
		drainCtx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
		lifecycleErr = lifecycle.Drain(drainCtx)
		cancel()
	}
	active.wait(20 * time.Second)
	stopErr := s.Stop()
	return errors.Join(lifecycleErr, stopErr, <-done)
}
