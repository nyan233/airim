package rpc

import (
	"context"
	"errors"
	"fmt"
	"log"
	"net"
	"os"
	"os/signal"
	"strconv"
	"sync"
	"syscall"
	"time"

	nameserverpb "github.com/nyan233/airim/infra/service/nameserver/client/pb"
	"github.com/nyan233/littlerpc/core/common/transport"
	"github.com/nyan233/littlerpc/core/server"
)

const listenNetwork = "airim_tcp"

var pendingListeners sync.Map

type readyServer struct {
	transport.ServerEngine
	ready chan struct{}
}

func (s readyServer) Start() error {
	if err := s.ServerEngine.Start(); err != nil {
		return err
	}
	close(s.ready)
	return nil
}

type readyBuilder struct {
	transport.ServerBuilder
	engine readyServer
}

func (b readyBuilder) Server() transport.ServerEngine { return b.engine }

func init() {
	transport.Manager.RegisterServerEngine(listenNetwork, func(config transport.NetworkServerConfig) transport.ServerBuilder {
		ready, _ := pendingListeners.Load(config.Addrs[0])
		builder := transport.NewNBioBaseServer("tcp", config)
		return readyBuilder{ServerBuilder: builder, engine: readyServer{builder.Server(), ready.(chan struct{})}}
	})
}

// Main runs a service until SIGINT or SIGTERM and reports process failures.
func Main(run func(context.Context) error) {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	if err := run(ctx); err != nil && !errors.Is(err, context.Canceled) {
		log.Print(err)
		os.Exit(1)
	}
}

// Serve publishes the methods on a protocol binding, registers the bound node,
// and drains requests after removing it from discovery.
func Serve(ctx context.Context, service string, handler any) error {
	port, err := Port(service, "rpc")
	if err != nil {
		return err
	}
	portText := strconv.Itoa(port)
	bind := net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), portText)
	bootstrap, err := Addr("nameserver", "rpc")
	if err != nil {
		if service == "metakv" {
			return serve(ctx, bind, service, handler, "", nil)
		}
		return err
	}
	host := os.Getenv("AIRIM_ADVERTISE_HOST")
	if host == "" {
		host = serviceHost(service)
	}
	address := net.JoinHostPort(host, portText)
	node := os.Getenv("AIRIM_NODE_ID")
	if node == "" {
		node = address
	}
	registration := &nameserverpb.RegisterRequest{Service: service, NodeId: node, Address: address}
	return serve(ctx, bind, service, handler, bootstrap, registration)
}

func serve(ctx context.Context, bind, service string, handler any, bootstrap string, registration *nameserverpb.RegisterRequest) error {
	if ctx.Err() != nil {
		return nil
	}
	ready := make(chan struct{})
	if _, loaded := pendingListeners.LoadOrStore(bind, ready); loaded {
		return fmt.Errorf("already creating an RPC listener on %s", bind)
	}
	active := newDrain()
	s := server.New(server.WithNetwork(listenNetwork), server.WithAddressServer(bind),
		server.WithExecPoolArgument(64, 512, 2048), server.WithPlugin(active))
	pendingListeners.Delete(bind)
	if err := s.RegisterClass(service, handler, nil); err != nil {
		return fmt.Errorf("register RPC methods for %s: %w", service, err)
	}
	done := make(chan error, 1)
	go func() { done <- s.Service() }()
	select {
	case err := <-done:
		return fmt.Errorf("listen for %s on %s: %w", service, bind, err)
	case <-ready:
	}

	registerCtx, cancelRegister := context.WithCancel(ctx)
	defer cancelRegister()
	registrationDone := make(chan struct{})
	go func() {
		defer close(registrationDone)
		if registration != nil {
			registerNode(registerCtx, bootstrap, registration)
		}
	}()

	select {
	case err := <-done:
		return err
	case <-ctx.Done():
	}
	cancelRegister()
	<-registrationDone
	if registration != nil {
		removeCtx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
		remove := &nameserverpb.UnregisterRequest{Service: registration.Service, NodeId: registration.NodeId, Address: registration.Address}
		err := post(removeCtx, bootstrap, "nameserver", "Unregister", "pb", remove, &nameserverpb.UnregisterResponse{})
		cancel()
		if err != nil {
			log.Printf("unregister %s node %s: %v", service, registration.NodeId, err)
		}
	}
	active.wait(20 * time.Second)
	stopErr := s.Stop()
	return errors.Join(stopErr, <-done)
}

func registerNode(ctx context.Context, bootstrap string, request *nameserverpb.RegisterRequest) {
	delay := 250 * time.Millisecond
	for ctx.Err() == nil {
		// Let a registration already sent to nameserver finish before shutdown
		// sends the matching unregister request.
		callCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 3*time.Second)
		err := post(callCtx, bootstrap, "nameserver", "Register", "pb", request, &nameserverpb.RegisterResponse{})
		cancel()
		if err == nil {
			return
		}
		if delay == 250*time.Millisecond && ctx.Err() == nil {
			log.Printf("register %s node %s: %v", request.Service, request.NodeId, err)
		}
		timer := time.NewTimer(delay)
		select {
		case <-timer.C:
		case <-ctx.Done():
			timer.Stop()
			return
		}
		delay = min(2*delay, 5*time.Second)
	}
}
