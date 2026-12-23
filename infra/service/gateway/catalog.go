package main

import (
	"context"
	"fmt"
	"maps"
	"slices"
	"strings"
	"sync/atomic"
	"time"

	"github.com/nyan233/airim/infra/pb/options"
	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	metakvpb "github.com/nyan233/airim/infra/service/metakv/client/pb"
	jsoncodec "github.com/nyan233/jjs-go"
)

const (
	catalogKey    = "gateway/route-catalog/v1"
	nodeLease     = 45 * time.Second
	catalogPoll   = 2 * time.Second
	maxCatalogAge = 10 * time.Second
	maxLimit      = 1_000_000
)

type catalogKV interface {
	Get(context.Context, *metakvpb.GetRequest) (*metakvpb.GetResponse, error)
	Put(context.Context, *metakvpb.PutRequest) (*metakvpb.WriteResponse, error)
}

type quota struct {
	Rate  uint32
	Burst uint32
}

func (q quota) valid() bool {
	return q.Rate > 0 && q.Rate <= maxLimit && q.Burst > 0 && q.Burst <= maxLimit
}

func (q quota) pb() *gatewaypb.RateLimit {
	return &gatewaypb.RateLimit{RatePerSecond: q.Rate, Burst: q.Burst}
}

type methodSpec struct {
	RawHTTP        bool
	AllowAnonymous bool
	Credential     string
	Visibility     options.MethodVisibility
	Default        quota
}

type serviceNode struct {
	Kind      options.ServiceKind
	Methods   map[string]methodSpec
	ExpiresAt int64
}

type routeRecord struct {
	Kind     options.ServiceKind
	Spec     methodSpec
	Override quota
	Active   bool
	Version  uint64
}

func (r routeRecord) public() bool {
	return r.Active && r.Kind == options.ServiceKind_SERVICE_KIND_BIZ &&
		r.Spec.Visibility == options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL
}

func (r routeRecord) effective() quota {
	if r.Override.Rate != 0 {
		return r.Override
	}
	return r.Spec.Default
}

func (r routeRecord) pb(route string) *gatewaypb.Route {
	return &gatewaypb.Route{
		Route: route, Kind: r.Kind, Visibility: r.Spec.Visibility, AllowAnonymous: r.public() && r.Spec.AllowAnonymous,
		DefaultLimit: r.Spec.Default.pb(), EffectiveLimit: r.effective().pb(),
		Overridden: r.Override.Rate != 0, Version: r.Version,
	}
}

type catalogData struct {
	Revision uint64
	Nodes    map[string]map[string]serviceNode
	Routes   map[string]routeRecord
}

type catalogSnapshot struct {
	catalogData
	kvVersion uint64
	readAt    time.Time
}

type catalog struct {
	kv      catalogKV
	current atomic.Pointer[catalogSnapshot]
}

func (c *catalog) load(ctx context.Context) (*catalogSnapshot, error) {
	readAt := time.Now()
	result, err := c.kv.Get(ctx, &metakvpb.GetRequest{Key: catalogKey})
	if err != nil {
		return nil, fmt.Errorf("load route catalog: %w", err)
	}
	snapshot := &catalogSnapshot{kvVersion: result.GetVersion(), readAt: readAt}
	if result.GetExists() {
		if err := jsoncodec.Unmarshal(result.GetValue(), &snapshot.catalogData); err != nil {
			return nil, fmt.Errorf("decode route catalog: %w", err)
		}
	}
	if snapshot.Nodes == nil {
		snapshot.Nodes = make(map[string]map[string]serviceNode)
	}
	if snapshot.Routes == nil {
		snapshot.Routes = make(map[string]routeRecord)
	}
	return snapshot, nil
}

func (c *catalog) publish(next *catalogSnapshot) {
	for {
		previous := c.current.Load()
		if previous != nil && (next.kvVersion < previous.kvVersion ||
			(next.kvVersion == previous.kvVersion && !next.readAt.After(previous.readAt))) {
			return
		}
		if c.current.CompareAndSwap(previous, next) {
			return
		}
	}
}

// transact retries metakv's CAS when another gateway changes a lease or a
// route. Route Versions are independent of lease renewals and other routes.
func (c *catalog) transact(ctx context.Context, change func(*catalogData, time.Time) (bool, error)) (*catalogSnapshot, error) {
	for range 12 {
		snapshot, err := c.load(ctx)
		if err != nil {
			return nil, err
		}
		now := time.Now()
		changed := snapshot.reconcile(now)
		if change != nil {
			updated, err := change(&snapshot.catalogData, now)
			if err != nil {
				return nil, err
			}
			changed = changed || updated
		}
		if changed {
			data, err := jsoncodec.Marshal(&snapshot.catalogData)
			if err != nil {
				return nil, err
			}
			nextVersion := snapshot.kvVersion + 1
			result, err := c.kv.Put(ctx, &metakvpb.PutRequest{
				Key: catalogKey, Value: data, Version: &nextVersion,
			})
			if err != nil {
				return nil, fmt.Errorf("save route catalog: %w", err)
			}
			if result.GetConflict() {
				continue
			}
			snapshot.kvVersion = result.GetVersion()
		}
		c.publish(snapshot)
		return snapshot, nil
	}
	return nil, reject(gatewaypb.ErrorCode_GATEWAY_CONFLICT, "route catalog changed concurrently, retry")
}

func (d *catalogData) reconcile(now time.Time) bool {
	changed := false
	for service, nodes := range d.Nodes {
		for id, node := range nodes {
			if node.ExpiresAt <= now.UnixMilli() {
				delete(nodes, id)
				changed = true
			}
		}
		if len(nodes) == 0 {
			delete(d.Nodes, service)
		}
	}
	return d.reconcileRoutes() || changed
}

func (d *catalogData) reconcileRoutes() bool {
	active := make(map[string]routeRecord)
	for service, nodes := range d.Nodes {
		type methodCount struct {
			spec  methodSpec
			count int
		}
		methods := make(map[string]methodCount)
		kind := options.ServiceKind_SERVICE_KIND_BIZ
		for _, node := range nodes {
			if node.Kind != options.ServiceKind_SERVICE_KIND_BIZ {
				kind = options.ServiceKind_SERVICE_KIND_INFRA
			}
			for name, spec := range node.Methods {
				current := methods[name]
				if current.count == 0 {
					current.spec = spec
				} else {
					if current.spec.RawHTTP != spec.RawHTTP || current.spec.Credential != spec.Credential || spec.Visibility != options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL {
						current.spec.Visibility = options.MethodVisibility_METHOD_VISIBILITY_INTERNAL
					}
					// During a rollout all live replicas must opt in.
					current.spec.AllowAnonymous = current.spec.AllowAnonymous && spec.AllowAnonymous
					current.spec.Default.Rate = min(current.spec.Default.Rate, spec.Default.Rate)
					current.spec.Default.Burst = min(current.spec.Default.Burst, spec.Default.Burst)
				}
				current.count++
				methods[name] = current
			}
		}
		for method, entry := range methods {
			if entry.count != len(nodes) {
				entry.spec.Visibility = options.MethodVisibility_METHOD_VISIBILITY_INTERNAL
			}
			active[service+"/"+method] = routeRecord{Kind: kind, Spec: entry.spec, Active: true}
		}
	}
	changed := false
	for route, next := range active {
		old := d.Routes[route]
		next.Override, next.Version = old.Override, old.Version
		if next != old {
			d.setRoute(route, next)
			changed = true
		}
	}
	for route, old := range d.Routes {
		if _, exists := active[route]; !exists && old.Active {
			old.Active = false
			d.setRoute(route, old)
			changed = true
		}
	}
	return changed
}

func (d *catalogData) setRoute(route string, record routeRecord) {
	d.Revision++
	record.Version = d.Revision
	d.Routes[route] = record
}

func (c *catalog) cached(now time.Time) *catalogSnapshot {
	snapshot := c.current.Load()
	if snapshot == nil || now.Sub(snapshot.readAt) > maxCatalogAge {
		return nil
	}
	return snapshot
}

func (s *catalogSnapshot) registered(service, node string, now time.Time) bool {
	return s.Nodes[service][node].ExpiresAt > now.UnixMilli()
}

func (s *catalogSnapshot) list(req *gatewaypb.ListRoutesRequest) *gatewaypb.ListRoutesResponse {
	limit := 50
	if req.GetLimit() != 0 {
		limit = int(min(req.GetLimit(), 200))
	}
	result := &gatewaypb.ListRoutesResponse{}
	for _, route := range slices.Sorted(maps.Keys(s.Routes)) {
		record := s.Routes[route]
		service, method, _ := strings.Cut(route, "/")
		if !record.Active || route <= req.GetAfterRoute() ||
			(req.GetService() != "" && req.GetService() != service) ||
			(req.GetMethod() != "" && req.GetMethod() != method) {
			continue
		}
		if len(result.Routes) == limit {
			result.NextRoute = result.Routes[limit-1].GetRoute()
			break
		}
		result.Routes = append(result.Routes, record.pb(route))
	}
	return result
}
