package syspush

import (
	"context"
	"os"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	push "github.com/nyan233/airim/service/syspush/client"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

type endpoints interface {
	ResolvePushEndpoint(context.Context, *userpb.PushBindingRequest) (*userpb.ResolvedPushEndpoint, error)
	InvalidatePushEndpoint(context.Context, *userpb.PushBindingRequest) (*userpb.PushEndpointResponse, error)
}

type Server struct {
	users  endpoints
	sender *fcm
	now    func() time.Time
}

func NewFromEnv(ctx context.Context) (*Server, error) {
	s := &Server{users: user.NewClient(os.Getenv("AIRIM_USER_ADDR")), now: time.Now}
	if !push.Enabled() {
		return s, nil
	}
	sender, err := newFCM(ctx)
	if err != nil {
		return nil, err
	}
	s.sender = sender
	metrics.Register(ctx,
		metrics.Counter("syspush_fcm_requests_total", "FCM HTTP requests attempted.", func() float64 { return float64(sender.attempted.Load()) }),
		metrics.Counter("syspush_fcm_accepted_total", "Requests accepted by FCM, independent of device display.", func() float64 { return float64(sender.accepted.Load()) }),
		metrics.Counter("syspush_fcm_unknown_total", "FCM attempts requiring manual reconciliation.", func() float64 { return float64(sender.unknown.Load()) }),
	)
	bus := mq.NewClient(os.Getenv("AIRIM_MQ_ADDR"))
	go make(mq.OutboxWake, 1).Run(ctx, ServiceName, func(ctx context.Context) (bool, error) {
		return false, push.Subscribe(ctx, bus)
	})
	return s, nil
}
