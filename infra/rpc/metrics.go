package rpc

import (
	"context"
	"errors"
	"reflect"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"github.com/nyan233/littlerpc/core/middle/plugin"
	rpcerror "github.com/nyan233/littlerpc/core/protocol/error"
	"github.com/prometheus/client_golang/prometheus"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/emptypb"
	"google.golang.org/protobuf/types/known/wrapperspb"
)

const metricsService = "prometheus"
const metricsMethod = "Metrics"
const metricsRPC = metricsService + "." + metricsMethod

type prometheusMethods struct{ registry *prometheus.Registry }

func (m *prometheusMethods) Metrics(ctx *lrpcctx.Context, _ *emptypb.Empty) (*wrapperspb.BytesValue, error) {
	if HeadersFromContext(ctx).FromService == "gateway" {
		return nil, errors.New("metrics RPC is internal only")
	}
	data, err := metrics.Text(m.registry)
	if err != nil {
		return nil, err
	}
	return wrapperspb.Bytes(data), nil
}

// FetchMetrics scrapes a specific node over its existing RPC listener.
func FetchMetrics(ctx context.Context, addr string) ([]byte, error) {
	if addr == "" {
		return nil, errors.New("metrics RPC requires a node address")
	}
	res := new(wrapperspb.BytesValue)
	if err := Call(ctx, addr, metricsService, metricsMethod, &emptypb.Empty{}, res); err != nil {
		return nil, err
	}
	if len(res.Value) == 0 || len(res.Value) > metrics.MaxTextSize {
		return nil, errors.New("invalid RPC metric snapshot size")
	}
	return res.Value, nil
}

type rpcMetrics struct {
	plugin.AbstractServer
	calls   *prometheus.CounterVec
	latency *prometheus.HistogramVec
	active  prometheus.Gauge
}

func newRPCMetrics() *rpcMetrics {
	return &rpcMetrics{
		calls:   prometheus.NewCounterVec(prometheus.CounterOpts{Name: "airim_rpc_requests_total", Help: "Completed RPC calls."}, []string{"method", "result"}),
		latency: prometheus.NewHistogramVec(prometheus.HistogramOpts{Name: "airim_rpc_request_duration_seconds", Help: "RPC handler duration in seconds."}, []string{"method"}),
		active:  prometheus.NewGauge(prometheus.GaugeOpts{Name: "airim_rpc_in_flight", Help: "RPC calls executing their handlers."}),
	}
}

type metricsStarted struct{}

func (m *rpcMetrics) Call4S(ctx *lrpcctx.Context, _ []reflect.Value, incoming rpcerror.LErrorDesc) rpcerror.LErrorDesc {
	if incoming == nil && ctx != nil && ctx.ServiceName != metricsRPC && ctx.ServiceName != nodeService+".Identity" {
		ctx.SetValue(metricsStarted{}, time.Now())
		m.active.Inc()
	}
	return nil
}

func (m *rpcMetrics) AfterCall4S(ctx *lrpcctx.Context, _, results []reflect.Value, callErr rpcerror.LErrorDesc) rpcerror.LErrorDesc {
	if ctx == nil {
		return nil
	}
	started, ok := ctx.Value(metricsStarted{}).(time.Time)
	if !ok {
		return nil
	}
	ctx.SetValue(metricsStarted{}, nil)
	m.active.Dec()
	m.latency.WithLabelValues(ctx.ServiceName).Observe(time.Since(started).Seconds())
	result := "ok"
	if callFailure(results, callErr) != nil || hasResponseError(results) {
		result = "error"
	}
	m.calls.WithLabelValues(ctx.ServiceName, result).Inc()
	return nil
}

func hasResponseError(results []reflect.Value) bool {
	if len(results) == 0 || !results[0].IsValid() {
		return false
	}
	response := results[0].Interface()
	if value, ok := response.(interface{ RPCError() error }); ok {
		msg, isProto := response.(proto.Message)
		return (!isProto || msg.ProtoReflect().IsValid()) && value.RPCError() != nil
	}
	// Database exposes its legacy error envelope as a protobuf failure field.
	if msg, ok := response.(proto.Message); ok {
		value := msg.ProtoReflect()
		field := value.Descriptor().Fields().ByName("failure")
		return field != nil && value.Has(field)
	}
	return false
}
