package admin

import (
	"context"
	"time"

	"github.com/nyan233/airim/infra/logquery"
	"github.com/nyan233/airim/infra/rpc"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
	syspush "github.com/nyan233/airim/service/syspush/client"
	pushpb "github.com/nyan233/airim/service/syspush/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

type pushDispatch struct {
	route   func(context.Context, user.Hint) error
	targets func(context.Context, *userpb.PushTargetsRequest) (*userpb.PushTargetsResponse, error)
	publish func(context.Context, *mqpb.PublishBatchRequest) (*mqpb.PublishBatchResponse, error)
}

func (s *Server) dispatchPushTest(ctx context.Context, test *pb.PushTest) error {
	d := pushDispatch{
		route: func(ctx context.Context, hint user.Hint) error {
			return user.PublishHints(ctx, s.mqtt, s.users, []user.Hint{hint})[0]
		},
		targets: s.users.BatchPushTargets,
		publish: s.mq.PublishBatch,
	}
	return d.send(ctx, test)
}

func (d pushDispatch) send(ctx context.Context, test *pb.PushTest) error {
	// PublishHints refreshes device ownership, route and login. It reports
	// only a confirmed offline route or a successful MQTT schedule.
	var reported, online bool
	err := d.route(ctx, user.Hint{
		UserID: test.UserId, OnlyDevice: test.DeviceId,
		Notification: &mqttpb.Notification{
			EventId: test.TestId, EventType: syspush.Test, SchemaVersion: 1,
			Payload: []byte(test.TestCode), CreatedAtMs: test.CreatedAtMs,
		},
		Report: func(device string, scheduled bool) {
			if device == test.DeviceId {
				reported, online = true, scheduled
			}
		},
	})
	switch {
	case err != nil:
		return err
	case !reported:
		test.Stage, test.Detail = "SKIPPED", "设备不属于该用户、已失效或登录已过期"
		return nil
	case online:
		test.Channel, test.Stage = "MQTT", "MQTT_SCHEDULED"
		return nil
	case !syspush.Enabled():
		test.Stage, test.Detail = "SKIPPED", "设备离线，远程推送未启用"
		return nil
	}

	out, err := d.targets(ctx, &userpb.PushTargetsRequest{Candidates: []*userpb.PushCandidate{{
		UserId: test.UserId, DeviceId: test.DeviceId, CreatedAtMs: test.CreatedAtMs,
	}}})
	if err != nil {
		return err
	}
	if len(out.GetTargets()) != 1 {
		return reject(pb.ErrorCode_ADMIN_UNAVAILABLE, "incomplete push target")
	}
	target := out.Targets[0]
	if !target.GetActive() || target.GetBindingRef() == "" {
		test.Stage, test.Detail = "SKIPPED", "设备离线，登录已过期或无可用 FCM 绑定"
		return nil
	}
	event, err := syspush.NewEvent(syspush.Test, test.TestId, test.CreatedAtMs,
		&pushpb.Push{BindingRef: target.BindingRef, TestCode: test.TestCode})
	if err != nil {
		return err
	}
	test.Channel, test.EventId = "FCM", event.EventId
	batch, err := d.publish(ctx, &mqpb.PublishBatchRequest{Messages: []*mqpb.Message{event}})
	if err != nil {
		return err
	}
	if len(batch.GetResults()) != 1 || batch.Results[0] == nil {
		return reject(pb.ErrorCode_ADMIN_UNAVAILABLE, "missing MQ publish result")
	}
	if err := batch.Results[0].RPCError(); err != nil {
		return err
	}
	loc := batch.Results[0].Location
	if loc.GetTopic() != syspush.Topic {
		return reject(pb.ErrorCode_ADMIN_UNAVAILABLE, "missing MQ location")
	}
	test.Location, test.Stage = loc, "QUEUED"
	return nil
}

func (s *Server) refreshPushTest(ctx context.Context, test *pb.PushTest, logs bool) {
	if loc := test.Location; loc != nil {
		reply, err := s.mq.GetDelivery(ctx, &mqpb.AdminRequest{
			Topic: syspush.Topic, SubscriptionId: syspush.Subscription,
			Partition: loc.Partition, Offset: loc.Offset,
		})
		if err != nil {
			test.Stage, test.LastError = "UNKNOWN", rpc.PublicError(ctx, ServiceName, err).Status()
		} else {
			applyPushDelivery(test, reply.GetDeliveries())
		}
	}
	if !logs || s.logs == nil {
		return
	}
	// Log correlation is optional. A slow or unreachable backend must not
	// hide a known MQ outcome. Send logs arrive in descending time order.
	lookup, cancel := context.WithTimeout(ctx, 2*time.Second)
	defer cancel()
	page, err := s.logs.Search(lookup, logquery.SearchOptions{
		Options: logquery.Options{
			Start: time.UnixMilli(test.CreatedAtMs).Add(-time.Minute),
			End:   time.UnixMilli(test.ExpiresAtMs).Add(time.Minute), Limit: 100,
		},
		Service: "syspush", Keyword: test.EventId,
	})
	if err == nil && !page.Truncated && page.NextCursor == "" {
		applyPushLogs(test, page.Entries)
	}
}

func applyPushDelivery(test *pb.PushTest, deliveries []*mqpb.Delivery) {
	test.Stage = "UNKNOWN"
	if len(deliveries) != 1 {
		return
	}
	d := deliveries[0]
	if d.GetEventId() != test.EventId || d.SubscriptionId != syspush.Subscription || !proto.Equal(d.Location, test.Location) {
		return
	}
	test.Attempts, test.NextRetryAtMs, test.LastError = d.Attempts, d.NextRetryAtMs, d.LastError
	switch d.State {
	case mqpb.DeliveryState_PENDING, mqpb.DeliveryState_INFLIGHT:
		test.Stage = "QUEUED"
	case mqpb.DeliveryState_RETRY:
		test.Stage = "RETRY"
	case mqpb.DeliveryState_BLOCKED:
		test.Stage = "BLOCKED"
	case mqpb.DeliveryState_COMPLETED:
		test.Stage = "COMPLETED"
	}
}

func applyPushLogs(test *pb.PushTest, entries []logquery.Entry) {
	var count uint32
	for _, entry := range entries {
		if entry["service"] != "syspush" || entry["event_id"] != test.EventId || entry["_msg"] != "FCM send "+test.EventId {
			continue
		}
		// Only expose the known outcome labels, never raw logs or provider messages.
		switch result := entry["fcm_result"]; result {
		case "accepted", "rejected", "retry", "unknown", "unregistered":
			if count == 0 {
				test.FcmResult = result
			}
			count++
		}
	}
	if count > 0 {
		test.FcmRequests = &count
	}
}
