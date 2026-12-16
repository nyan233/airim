package rpc

import (
	"context"
	"errors"
	"slices"
	"sync"

	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"github.com/nyan233/littlerpc/core/middle/ns"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

// Like the metrics endpoint, this internal method shares the service's
// listener, caller policy and drain. It isn't in the HTTP route catalog.
const nodeService = "airimNode"

type nodeMethods struct{ service, id string }

func (m *nodeMethods) Identity(_ *lrpcctx.Context, expected *wrapperspb.StringValue) (*wrapperspb.StringValue, error) {
	if expected.GetValue() != m.service {
		return nil, errors.New("unexpected RPC service")
	}
	return wrapperspb.String(m.id), nil
}

// Node binds a logical identity to a current RPC endpoint. Swarm task IPs
// change on restart and DNS answer order has no relation to task slots.
type Node struct{ ID, Address string }

// Discover is for routing by node ID, checking gateway leases and scraping
// individual tasks. Ordinary RPCs only use DNS and littlerpc random selection.
func Discover(ctx context.Context, service string) ([]Node, error) {
	e, err := discovery.lookup(ctx, service)
	if errors.Is(err, ErrNoNodes) {
		return nil, nil
	}
	if err != nil {
		return nil, &DiscoveryError{Service: service, Cause: err}
	}
	if e.fixed != nil {
		return slices.Clone(*e.identified.Load()), nil
	}
	e.once.Do(func() { close(e.wantIDs) })
	select {
	case <-ctx.Done():
		return nil, ctx.Err()
	case <-discovery.ctx.Done():
		return nil, discovery.ctx.Err()
	case <-e.haveIDs:
		return slices.Clone(*e.identified.Load()), nil
	}
}

func (e *dnsService) identify(parent context.Context, all []ns.Node) []ns.Node {
	ctx, cancel := context.WithTimeout(parent, dnsTimeout)
	defer cancel()
	nodes := make([]Node, len(all))
	var wg sync.WaitGroup
	for i, endpoint := range all {
		wg.Add(1)
		go func() {
			defer wg.Done()
			id := new(wrapperspb.StringValue)
			if err := Call(ctx, endpoint.Addr, nodeService, "Identity", wrapperspb.String(e.service), id); err == nil && id.Value != "" {
				nodes[i] = Node{ID: id.Value, Address: endpoint.Addr}
			}
		}()
	}
	wg.Wait()
	var live []ns.Node
	if e.fixed != nil {
		for i, n := range nodes {
			if n.ID != "" {
				live = append(live, all[i])
			}
		}
	}
	nodes = slices.DeleteFunc(nodes, func(n Node) bool { return n.ID == "" })
	e.identified.Store(&nodes)
	return live
}
