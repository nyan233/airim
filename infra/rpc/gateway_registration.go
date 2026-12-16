package rpc

import (
	"context"
	"log/slog"
	"os"
	"time"

	"github.com/nyan233/airim/infra/pb/options"
	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	"google.golang.org/protobuf/proto"
)

// Catalog publication runs independently of DNS discovery. Periodic publication
// restores the catalog after a gateway restart without restarting services.
func announceGatewayMetadata(ctx context.Context, service, node string, handler any) {
	source, ok := handler.(interface {
		GatewayMetadata() *options.ServiceMetadata
	})
	if !ok {
		return
	}
	metadata := source.GatewayMetadata()
	if metadata == nil || metadata.GetService() != service {
		slog.ErrorContext(ctx, "invalid gateway service metadata", "service", service)
		return
	}
	metadata = proto.CloneOf(metadata)
	if node == "" {
		node = os.Getenv("AIRIM_NODE_ID")
		if node == "" {
			node, _ = os.Hostname()
		}
	}
	request := &gatewaypb.RegisterServiceRequest{Metadata: metadata, NodeId: node}
	ctx = WithHeaders(ctx, Headers{FromService: service})
	publishGatewayMetadata(ctx, 10*time.Second, func(ctx context.Context) error {
		return Call(ctx, "", "gateway", "RegisterService", request, &gatewaypb.RegisterServiceResponse{})
	})
}

func publishGatewayMetadata(ctx context.Context, refresh time.Duration, send func(context.Context) error) {
	retry := 250 * time.Millisecond
	failed := false
	for ctx.Err() == nil {
		callCtx, cancel := context.WithTimeout(ctx, 3*time.Second)
		err := send(callCtx)
		cancel()
		if ctx.Err() != nil {
			return
		}
		delay := refresh
		if err != nil {
			if !failed {
				slog.WarnContext(ctx, "publish gateway metadata failed; retrying", "error", err)
			}
			failed = true
			delay = retry
			retry = min(2*retry, 5*time.Second)
		} else {
			failed = false
			retry = 250 * time.Millisecond
		}
		timer := time.NewTimer(delay)
		select {
		case <-ctx.Done():
			timer.Stop()
			return
		case <-timer.C:
		}
	}
}
