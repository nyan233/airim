package main

import (
	"context"
	"errors"
	"fmt"
	"net"
	"net/http"
	"os"
	"strconv"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	nameserver "github.com/nyan233/airim/infra/service/nameserver/client"
	"github.com/nyan233/airim/infra/service/nameserver/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

const serviceName = "rpc-metrics"

type exporter struct {
	services []string
	discover func(context.Context, *pb.DiscoverRequest) (*pb.DiscoverResponse, error)
	fetch    func(context.Context, string) ([]byte, error)
	mu       sync.RWMutex
	nodes    map[string]string
}

type targetGroup struct {
	Targets []string          `json:"targets"`
	Labels  map[string]string `json:"labels"`
}

func (e *exporter) targets(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 5*time.Second)
	defer cancel()
	groups := make([]targetGroup, 0)
	nodes := make(map[string]string)
	for _, service := range e.services {
		res, err := e.discover(ctx, &pb.DiscoverRequest{Service: service})
		if err != nil {
			// Prometheus keeps the previous discovery result on HTTP errors.
			http.Error(w, "cannot refresh RPC targets", http.StatusServiceUnavailable)
			return
		}
		for _, node := range res.GetNodes() {
			id := service + "/" + node.GetNodeId()
			nodes[id] = node.GetAddress()
			groups = append(groups, targetGroup{
				Targets: []string{node.GetAddress()},
				Labels:  map[string]string{"service": service, "instance": node.GetNodeId(), "__param_target": id},
			})
		}
	}
	data, err := jjs.Marshal(groups)
	if err != nil {
		http.Error(w, "cannot encode RPC targets", http.StatusInternalServerError)
		return
	}
	e.mu.Lock()
	e.nodes = nodes
	e.mu.Unlock()
	w.Header().Set("Content-Type", "application/json")
	_, _ = w.Write(data)
}

func (e *exporter) probe(w http.ResponseWriter, r *http.Request) {
	e.mu.RLock()
	address := e.nodes[r.URL.Query().Get("target")]
	e.mu.RUnlock()
	if address == "" {
		http.Error(w, "unknown RPC target", http.StatusNotFound)
		return
	}
	ctx, cancel := context.WithTimeout(r.Context(), 4*time.Second)
	defer cancel()
	data, err := e.fetch(ctx, address)
	if err != nil {
		http.Error(w, "RPC metrics unavailable", http.StatusBadGateway)
		return
	}
	w.Header().Set("Content-Type", metrics.ContentType)
	_, _ = w.Write(data)
}

func run(ctx context.Context) error {
	file := os.Getenv("AIRIM_SERVICES_FILE")
	if file == "" {
		file = "services.json"
	}
	services, err := rpc.ReadServices(file)
	if err != nil {
		return err
	}
	port, err := rpc.Port(serviceName, "http")
	if err != nil {
		return err
	}
	e := &exporter{discover: nameserver.NewClient("").Discover, fetch: rpc.FetchMetrics}
	for _, service := range services {
		for _, port := range service.Ports {
			if port.Kind == "rpc" {
				e.services = append(e.services, service.Service)
				break
			}
		}
	}
	mux := http.NewServeMux()
	mux.HandleFunc("GET /targets", e.targets)
	mux.HandleFunc("GET /probe", e.probe)
	addr := net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), strconv.Itoa(port))
	server := &http.Server{Addr: addr, Handler: mux, ReadHeaderTimeout: 5 * time.Second, WriteTimeout: 8 * time.Second, IdleTimeout: 30 * time.Second}
	done := make(chan error, 1)
	go func() { done <- server.ListenAndServe() }()
	select {
	case err := <-done:
		return fmt.Errorf("metrics exporter: %w", err)
	case <-ctx.Done():
		shutdown, cancel := context.WithTimeout(context.Background(), 8*time.Second)
		defer cancel()
		err := server.Shutdown(shutdown)
		if err != nil {
			return errors.Join(err, server.Close())
		}
		err = <-done
		if errors.Is(err, http.ErrServerClosed) {
			return nil
		}
		return err
	}
}

func main() { rpc.Main(serviceName, run) }
