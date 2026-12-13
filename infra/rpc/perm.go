package rpc

import (
	"fmt"
	"log/slog"
	"os"
	"reflect"
	"strings"

	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"github.com/nyan233/littlerpc/core/middle/plugin"
	rpcerror "github.com/nyan233/littlerpc/core/protocol/error"
)

// denyFromEnv lists caller service names that a process refuses to serve. The
// values are matched against the from_service RPC header. Because the header is
// not authenticated, this is a network-boundary / misconfiguration guard: it
// stops gateway-forwarded calls into internal services, not a compromised
// caller on the internal network.
const denyFromEnv = "AIRIM_RPC_DENY_FROM_SERVICE"

type permission struct {
	plugin.AbstractServer
	denied map[string]struct{}
}

func newPermission(denied []string) *permission {
	p := &permission{denied: make(map[string]struct{}, len(denied))}
	for _, service := range denied {
		p.denied[service] = struct{}{}
	}
	return p
}

func permissionFromEnv(requiredDenied ...string) (*permission, error) {
	raw := strings.TrimSpace(os.Getenv(denyFromEnv))
	if raw == "" {
		if len(requiredDenied) > 0 {
			return newPermission(requiredDenied), nil
		}
		return nil, nil
	}
	denied := append([]string(nil), requiredDenied...)
	for _, item := range strings.Split(raw, ",") {
		service := strings.TrimSpace(item)
		if service == "" {
			return nil, fmt.Errorf("invalid %s: empty service name", denyFromEnv)
		}
		if !registryName.MatchString(service) {
			return nil, fmt.Errorf("invalid %s: service name %q", denyFromEnv, service)
		}
		denied = append(denied, service)
	}
	return newPermission(denied), nil
}

// Call4S rejects calls whose from_service header matches a denied caller. It is
// registered before the drain plugin so a rejected call never contributes to
// the in-flight counter; it therefore reads the raw wire header itself instead
// of depending on readHeaders.
func (p *permission) Call4S(pctx *lrpcctx.Context, args []reflect.Value, incoming rpcerror.LErrorDesc) rpcerror.LErrorDesc {
	if incoming != nil || len(args) == 0 {
		return nil
	}
	callCtx, ok := args[0].Interface().(*lrpcctx.Context)
	if !ok {
		return nil
	}
	caller := callCtx.Header.Load(HeaderFromService)
	if _, denied := p.denied[caller]; !denied {
		return nil
	}
	// Gateway's control plane owns exactly one metadata/configuration key.
	// This exception does not permit forwarding arbitrary infrastructure calls.
	if caller == "gateway" && pctx != nil &&
		(pctx.ServiceName == "metakv.Get" || pctx.ServiceName == "metakv.Put") && len(args) == 2 {
		if req, ok := args[1].Interface().(interface{ GetKey() string }); ok && req.GetKey() == "gateway/route-catalog/v1" {
			return nil
		}
	}
	attrs := []any{
		"caller_service", caller,
		"req_id", callCtx.Header.Load(HeaderReqID),
	}
	if pctx != nil {
		attrs = append(attrs, "target_service", pctx.ServiceName)
	}
	if remote := callCtx.RemoteAddr; remote != nil {
		attrs = append(attrs, "remote_addr", remote.String())
	}
	slog.Warn("rejected RPC call by caller policy", attrs...)
	return rpcerror.LNewStdError(rpcerror.ServerError,
		fmt.Sprintf("caller service %q is not allowed to access this service", caller))
}
