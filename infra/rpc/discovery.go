package rpc

import (
	"context"
	"errors"
	"fmt"
	"net"
	"os"
	"slices"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/nyan233/littlerpc/core/middle/ns"
)

const (
	dnsRefresh = 3 * time.Second
	dnsTimeout = 2 * time.Second
	maxStale   = 30 * time.Second
)

var discovery = newDNSStorage(net.DefaultResolver.LookupHost)
var _ ns.Storage = (*dnsStorage)(nil)

type dnsStorage struct {
	ctx       context.Context
	cancel    context.CancelFunc
	resolve   func(context.Context, string) ([]string, error)
	services  sync.Map // service -> *dnsService
	mu        sync.Mutex
	callbacks []func(string, int, []ns.Node)
}

type dnsService struct {
	service, host string
	port          int
	fixed         []ns.Node
	ready         chan struct{}
	current       atomic.Pointer[dnsSnapshot]
	// Only consumers of Discover need stable node IDs.
	wantIDs, haveIDs chan struct{}
	once             sync.Once
	identified       atomic.Pointer[[]Node]
}

type dnsSnapshot struct {
	version    int
	nodes      []ns.Node
	validUntil time.Time
	err        error
}

func newDNSStorage(resolve func(context.Context, string) ([]string, error)) *dnsStorage {
	ctx, cancel := context.WithCancel(context.Background())
	return &dnsStorage{ctx: ctx, cancel: cancel, resolve: resolve}
}

func (s *dnsStorage) Start() error { return nil } // Lazy, one watcher per used service.

// Unary PB, unary JSON and streaming clients each cache their own node list.
func (s *dnsStorage) SetUpdateCallback(fn func(string, int, []ns.Node)) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.callbacks = append(s.callbacks, fn)
}

func (s *dnsStorage) SetNodeList(string, int, []ns.Node) error {
	return errors.New("DNS service discovery is read-only")
}

func (s *dnsStorage) GetNodeList(key string) (int, []ns.Node, error) {
	entry, err := s.lookup(s.ctx, key)
	if err != nil {
		return 0, nil, err
	}
	v := entry.current.Load()
	return v.version, v.nodes, v.err
}

// Resolve a cold key before Post so its deadline is respected without holding
// littlerpc's global cache miss lock during a DNS query.
func (s *dnsStorage) lookup(ctx context.Context, key string) (*dnsService, error) {
	value, ok := s.services.Load(key)
	if !ok {
		entry, err := newDNSService(key)
		if err != nil {
			return nil, err
		}
		value, ok = s.services.LoadOrStore(key, entry)
		if !ok {
			go s.watch(entry)
		}
	}
	entry := value.(*dnsService)
	if entry.current.Load() == nil {
		select {
		case <-entry.ready:
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-s.ctx.Done():
			return nil, s.ctx.Err()
		}
	}
	v := entry.current.Load()
	if v.err != nil {
		return nil, v.err
	}
	return entry, nil
}

func newDNSService(key string) (*dnsService, error) {
	port, err := Port(key, "rpc")
	if err != nil {
		return nil, err
	}
	e := &dnsService{service: key, host: serviceHost(key), port: port, ready: make(chan struct{}), wantIDs: make(chan struct{}), haveIDs: make(chan struct{})}
	switch mode := os.Getenv("AIRIM_DISCOVERY_MODE"); mode {
	case "swarm":
		e.host = "tasks." + e.host
	case "", "local":
		// Process tests can run replicas on different ports without a DNS server.
		envName := "AIRIM_" + strings.ReplaceAll(strings.ToUpper(key), "-", "_") + "_RPC_ADDRS"
		if addrs := os.Getenv(envName); addrs != "" {
			for _, addr := range strings.Split(addrs, ",") {
				host, p, err := net.SplitHostPort(strings.TrimSpace(addr))
				n, parseErr := strconv.ParseUint(p, 10, 16)
				if err != nil || host == "" || parseErr != nil || n == 0 {
					return nil, fmt.Errorf("invalid address in %s", envName)
				}
				e.fixed = append(e.fixed, endpoint(host, int(n)))
			}
		}
	default:
		return nil, fmt.Errorf("invalid AIRIM_DISCOVERY_MODE %q", mode)
	}
	return e, nil
}

func endpoint(host string, port int) ns.Node {
	return ns.Node{Ip: net.ParseIP(host), Port: uint32(port), Addr: net.JoinHostPort(host, strconv.Itoa(port)), Priority: 1}
}

func (s *dnsStorage) watch(e *dnsService) {
	want := e.wantIDs
	s.refresh(e)
	ticker := time.NewTicker(dnsRefresh)
	defer ticker.Stop()
	for {
		select {
		case <-s.ctx.Done():
			return
		case <-want:
			want = nil
			e.identify(s.ctx, e.current.Load().nodes)
			close(e.haveIDs)
		case <-ticker.C:
			s.refresh(e)
			if want == nil {
				e.identify(s.ctx, e.current.Load().nodes)
			}
		}
	}
}

func (s *dnsStorage) refresh(e *dnsService) {
	prev := e.current.Load()
	v := &dnsSnapshot{nodes: e.fixed, validUntil: time.Now().Add(maxStale)}
	if e.fixed != nil {
		// Outside Swarm there is no orchestrator to remove stopped replicas.
		v.nodes = e.identify(s.ctx, e.fixed)
	} else {
		ctx, cancel := context.WithTimeout(s.ctx, dnsTimeout)
		hosts, err := s.resolve(ctx, e.host)
		cancel()
		if err != nil {
			var dnsErr *net.DNSError
			if !errors.As(err, &dnsErr) || !dnsErr.IsNotFound {
				// A temporary resolver outage must not drop live peers or retain
				// a stale task IP forever. NXDOMAIN means there are no tasks.
				if prev != nil && len(prev.nodes) > 0 && time.Now().Before(prev.validUntil) {
					return
				}
				v.err = err
			}
		} else {
			slices.Sort(hosts)
			for _, ip := range slices.Compact(hosts) {
				v.nodes = append(v.nodes, endpoint(ip, e.port))
			}
		}
	}
	if v.err == nil && len(v.nodes) == 0 {
		v.err = fmt.Errorf("%w for %s", ErrNoNodes, e.service)
	}
	if prev != nil {
		v.version = prev.version
		if slices.EqualFunc(prev.nodes, v.nodes, func(a, b ns.Node) bool { return a.Addr == b.Addr }) {
			e.current.Store(v)
			return
		}
	}
	v.version++
	e.current.Store(v)
	s.mu.Lock()
	callbacks := slices.Clone(s.callbacks)
	s.mu.Unlock()
	for _, update := range callbacks {
		update(e.service, v.version, v.nodes)
	}
	if prev == nil {
		close(e.ready)
	}
}
