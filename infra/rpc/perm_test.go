package rpc

import (
	"reflect"
	"strings"
	"testing"

	metakvpb "github.com/nyan233/airim/infra/service/metakv/client/pb"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/types/known/emptypb"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

func TestGatewayCatalogPermissionScope(t *testing.T) {
	policy := newPermission([]string{"gateway", "blocked"})
	for _, tc := range []struct {
		method, key, caller string
		allowed             bool
	}{
		{"metakv.Get", "gateway/route-catalog/v1", "gateway", true},
		{"metakv.Put", "gateway/route-catalog/v1", "gateway", true},
		{"metakv.Get", "service/user/config", "gateway", false},
		{"metakv.Put", "gateway/route-catalog/v1/extra", "gateway", false},
		{"metakv.Delete", "gateway/route-catalog/v1", "gateway", false},
		{"metakv.Watch", "gateway/route-catalog/v1", "gateway", false},
		{"metakv.WatchStream", "gateway/route-catalog/v1", "gateway", false},
		{"database.Get", "gateway/route-catalog/v1", "gateway", false},
		{"metakv.Get", "gateway/route-catalog/v1", "blocked", false},
	} {
		t.Run(tc.method+"/"+tc.key+"/"+tc.caller, func(t *testing.T) {
			ctx := lrpcctx.NewContext(t.Context())
			ctx.ServiceName = tc.method
			ctx.Header.Store(HeaderFromService, tc.caller)
			err := policy.Call4S(ctx, []reflect.Value{reflect.ValueOf(ctx), reflect.ValueOf(&metakvpb.GetRequest{Key: tc.key})}, nil)
			if (err == nil) != tc.allowed {
				t.Fatalf("allowed=%v, error=%v", tc.allowed, err)
			}
		})
	}
}

func TestPermissionRejectsDeniedCaller(t *testing.T) {
	t.Setenv(denyFromEnv, "gateway")
	base, addr := startLoopback(t, &loopbackRPC{})

	denied := WithHeaders(base, Headers{FromService: "gateway", ReqID: "req-denied"})
	if err := Call(denied, addr, "loopback", "Echo", &wrapperspb.UInt64Value{Value: 1}, new(wrapperspb.UInt64Value)); err == nil ||
		!strings.Contains(err.Error(), "not allowed") {
		t.Fatalf("denied caller error = %v", err)
	}
	if receiver, err := OpenServerStream[wrapperspb.StringValue](denied, addr, "loopback", "Watch", &emptypb.Empty{}, "pb"); err == nil {
		_ = receiver.Close()
		t.Fatal("denied caller opened a stream")
	} else if !strings.Contains(err.Error(), "not allowed") {
		t.Fatalf("denied stream error = %v", err)
	}

	allowed := WithHeaders(base, Headers{FromService: "user"})
	if err := Call(allowed, addr, "loopback", "Echo", &wrapperspb.UInt64Value{Value: 2}, new(wrapperspb.UInt64Value)); err != nil {
		t.Fatalf("allowed caller: %v", err)
	}

	if err := Call(base, addr, "loopback", "Empty", &emptypb.Empty{}, new(emptypb.Empty)); err != nil {
		t.Fatalf("caller without from_service: %v", err)
	}
}

func TestPermissionFromEnv(t *testing.T) {
	t.Run("required denied callers", func(t *testing.T) {
		for _, configured := range []string{"", "other-service"} {
			t.Setenv(denyFromEnv, configured)
			policy, err := permissionFromEnv("gateway")
			if err != nil || policy == nil {
				t.Fatalf("policy: %v %v", policy, err)
			}
			if _, denied := policy.denied["gateway"]; !denied {
				t.Fatal("required gateway restriction removed")
			}
			if configured != "" {
				if _, denied := policy.denied[configured]; !denied {
					t.Fatal("configured restriction lost")
				}
			}
		}
	})
	t.Run("empty", func(t *testing.T) {
		t.Setenv(denyFromEnv, "")
		policy, err := permissionFromEnv()
		if err != nil || policy != nil {
			t.Fatalf("policy = %v, err = %v", policy, err)
		}
	})
	t.Run("multiple", func(t *testing.T) {
		t.Setenv(denyFromEnv, "gateway, metakvctl")
		policy, err := permissionFromEnv()
		if err != nil || policy == nil || len(policy.denied) != 2 {
			t.Fatalf("policy = %v, err = %v", policy, err)
		}
	})
	t.Run("invalid", func(t *testing.T) {
		for _, raw := range []string{"gateway,,", "bad service"} {
			t.Setenv(denyFromEnv, raw)
			if _, err := permissionFromEnv(); err == nil {
				t.Fatalf("%s: expected an error", raw)
			}
		}
	})
}
