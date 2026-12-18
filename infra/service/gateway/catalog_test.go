package main

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"sync"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/pb/options"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/gateway/client/pb"
	metakvpb "github.com/nyan233/airim/infra/service/metakv/client/pb"
)

type catalogStore struct {
	mu      sync.Mutex
	value   []byte
	version uint64
}

func (s *catalogStore) Get(_ context.Context, req *metakvpb.GetRequest) (*metakvpb.GetResponse, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if req.GetKey() != catalogKey {
		return nil, fmt.Errorf("unexpected metakv key: %q", req.GetKey())
	}
	return &metakvpb.GetResponse{Exists: s.version > 0, Value: bytes.Clone(s.value), Version: s.version}, nil
}

func (s *catalogStore) Put(_ context.Context, req *metakvpb.PutRequest) (*metakvpb.WriteResponse, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if req.GetKey() != catalogKey {
		return nil, fmt.Errorf("unexpected metakv key: %q", req.GetKey())
	}
	if req.Version == nil || req.GetVersion() != s.version+1 {
		return &metakvpb.WriteResponse{Conflict: true, Version: s.version}, nil
	}
	s.version++
	s.value = bytes.Clone(req.GetValue())
	return &metakvpb.WriteResponse{Version: s.version}, nil
}

func metadata(kind options.ServiceKind, service string, methods ...*options.MethodMetadata) *options.ServiceMetadata {
	return &options.ServiceMetadata{Kind: kind, Service: service, Methods: methods}
}

func method(name string, visibility options.MethodVisibility, rate uint32) *options.MethodMetadata {
	return &options.MethodMetadata{Name: name, Visibility: visibility, RatePerSecond: rate, Burst: rate}
}

func serviceContext(t *testing.T, service string) context.Context {
	t.Helper()
	return rpc.WithHeaders(t.Context(), rpc.Headers{FromService: service})
}

func errorCode(t *testing.T, err error, code pb.ErrorCode) {
	t.Helper()
	var remote *rpc.RemoteError
	if !errors.As(err, &remote) || remote.Source != "gateway" || remote.Code != int32(code) {
		t.Fatalf("wanted gateway error %v, got %v", code, err)
	}
}

func TestAnonymousRequiresAllReplicas(t *testing.T) {
	const biz = options.ServiceKind_SERVICE_KIND_BIZ
	const external = options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL
	login := method("Login", external, 5)
	login.AllowAnonymous = true
	if _, err := validateRegistration(metadata(options.ServiceKind_SERVICE_KIND_INFRA, "user", login), "a"); err == nil {
		t.Fatal("infra method accepted anonymous access")
	}
	login.Visibility = options.MethodVisibility_METHOD_VISIBILITY_INTERNAL
	if _, err := validateRegistration(metadata(biz, "user", login), "a"); err == nil {
		t.Fatal("internal method accepted anonymous access")
	}
	login.Visibility = external
	a, err := validateRegistration(metadata(biz, "user", login), "a")
	if err != nil {
		t.Fatal(err)
	}
	b, err := validateRegistration(metadata(biz, "user", method("Login", external, 10)), "b")
	if err != nil {
		t.Fatal(err)
	}
	const route = "user/Login"
	d := catalogData{
		Nodes:  map[string]map[string]serviceNode{"user": {"a": a, "b": b}},
		Routes: map[string]routeRecord{route: {Override: quota{50, 50}}},
	}
	for _, agree := range []bool{false, true, false} {
		d.Nodes["user"]["b"] = b
		if agree {
			d.Nodes["user"]["b"] = a
		}
		d.reconcileRoutes()
		r := d.Routes[route]
		if !r.public() || r.pb(route).AllowAnonymous != agree || r.effective().Rate != 50 {
			t.Fatalf("replica agreement %v, got %+v", agree, r)
		}
	}
}

func TestCatalogRolloutAndOverridesAcrossInstances(t *testing.T) {
	store := &catalogStore{}
	a := &Server{catalog: &catalog{kv: store}}
	b := &Server{catalog: &catalog{kv: store}}
	admin := serviceContext(t, "admin")
	message := serviceContext(t, "message")
	const biz = options.ServiceKind_SERVICE_KIND_BIZ
	const external = options.MethodVisibility_METHOD_VISIBILITY_EXTERNAL
	const internal = options.MethodVisibility_METHOD_VISIBILITY_INTERNAL
	latest := &pb.RegisterServiceRequest{
		NodeId: "new", Metadata: metadata(biz, "message", method("Send", external, 500), method("NewAPI", external, 500)),
	}
	old := &pb.RegisterServiceRequest{
		NodeId: "old", Metadata: metadata(biz, "message", method("Send", internal, 100)),
	}
	register := func(server *Server, request *pb.RegisterServiceRequest) {
		t.Helper()
		if _, err := server.RegisterService(message, request); err != nil {
			t.Fatal(err)
		}
	}
	send := func(server *Server) *pb.Route {
		t.Helper()
		result, err := server.GetRateLimit(admin, &pb.RouteRequest{Route: "message/Send"})
		if err != nil {
			t.Fatal(err)
		}
		return result.GetRoute()
	}
	_, err := a.RegisterService(serviceContext(t, "user"), latest)
	errorCode(t, err, pb.ErrorCode_GATEWAY_PERMISSION_DENIED)
	_, err = a.ListRoutes(message, &pb.ListRoutesRequest{})
	errorCode(t, err, pb.ErrorCode_GATEWAY_PERMISSION_DENIED)

	register(a, latest)
	defaultRoute := send(b)
	if defaultRoute.GetVisibility() != external || defaultRoute.GetDefaultLimit().GetRatePerSecond() != 500 {
		t.Fatalf("unexpected initial route: %v", defaultRoute)
	}
	override := &pb.UpdateRateLimitRequest{
		Route: "message/Send", Limit: &pb.RateLimit{RatePerSecond: 10, Burst: 20}, Version: defaultRoute.GetVersion(),
	}
	result, err := b.UpdateRateLimit(admin, override)
	if err != nil || !result.GetRoute().GetOverridden() {
		t.Fatalf("update route: %v %v", result, err)
	}
	_, err = a.UpdateRateLimit(admin, override)
	errorCode(t, err, pb.ErrorCode_GATEWAY_CONFLICT)
	register(a, latest)
	if got := send(b).GetVersion(); got != result.GetRoute().GetVersion() {
		t.Fatalf("unchanged lease changed route version from %d to %d", result.GetRoute().GetVersion(), got)
	}

	register(b, old)
	current := send(a)
	if current.GetVisibility() != internal || current.GetDefaultLimit().GetRatePerSecond() != 100 ||
		current.GetEffectiveLimit().GetRatePerSecond() != 10 {
		t.Fatalf("rollout must keep restrictive visibility/default and preserve override: %v", current)
	}
	list, err := a.ListRoutes(admin, &pb.ListRoutesRequest{Limit: 1, Service: "message"})
	if err != nil || len(list.GetRoutes()) != 1 || list.GetNextRoute() != "message/NewAPI" ||
		list.GetRoutes()[0].GetVisibility() != internal {
		t.Fatalf("expected missing node method to be internal: %v %v", list, err)
	}
	list, err = a.ListRoutes(admin, &pb.ListRoutesRequest{AfterRoute: list.GetNextRoute(), Method: "Send"})
	if err != nil || len(list.GetRoutes()) != 1 || list.GetNextRoute() != "" {
		t.Fatalf("filter/page: %v %v", list, err)
	}

	_, err = a.catalog.transact(admin, func(data *catalogData, now time.Time) (bool, error) {
		expired := data.Nodes["message"]["old"]
		expired.ExpiresAt = now.Add(-time.Second).UnixMilli()
		data.Nodes["message"]["old"] = expired
		return data.reconcile(now), nil
	})
	if err != nil {
		t.Fatal(err)
	}
	current = send(b)
	if current.GetVisibility() != external || current.GetEffectiveLimit().GetBurst() != 20 ||
		current.GetDefaultLimit().GetRatePerSecond() != 500 || a.catalog.current.Load().registered("message", "old", time.Now()) {
		t.Fatalf("expected surviving metadata and override after lease expiry: %v", current)
	}
	result, err = a.ResetRateLimit(admin, &pb.ResetRateLimitRequest{Route: "message/Send", Version: current.GetVersion()})
	if err != nil || result.GetRoute().GetOverridden() || result.GetRoute().GetEffectiveLimit().GetRatePerSecond() != 500 {
		t.Fatalf("reset route: %v %v", result, err)
	}
}
