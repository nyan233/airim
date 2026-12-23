package client

import (
	"context"
	"errors"
	"log/slog"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

type TopicPublisher interface {
	BatchPublisher
	CreateTopic(context.Context, *pb.AdminRequest) (*pb.AdminResponse, error)
}

type NotificationBus interface {
	TopicPublisher
	CreateSubscription(context.Context, *pb.AdminRequest) (*pb.AdminResponse, error)
}

// Notifications hands committed hints to MQ. The owning service supplies the
// wire payload and stores only unconfirmed events in its own retry table.
type Notifications[T any] struct {
	bus                          NotificationBus
	service, topic, subscription string
	encode                       func(T) (*pb.Message, error)
	wake                         OutboxWake
}

func NewNotifications[T any](bus NotificationBus, service string, encode func(T) (*pb.Message, error)) *Notifications[T] {
	return &Notifications[T]{bus: bus, service: service, topic: service + ".notifications.v1", subscription: service + "-notifications-v1", encode: encode, wake: make(OutboxWake, 1)}
}

func (q *Notifications[T]) subscribe(ctx context.Context) error {
	_, err := q.bus.CreateTopic(ctx, &pb.AdminRequest{
		TopicConfig: &pb.Topic{Name: q.topic, Partitions: 1, Mode: pb.DeliveryMode_CONCURRENT, MaxInflightPerPartition: 16, MaxBytes: 256 << 20},
		OperationId: q.topic + ".topic", Reason: "device sync hints",
	})
	if err != nil {
		return err
	}
	_, err = q.bus.CreateSubscription(ctx, &pb.AdminRequest{
		SubscriptionConfig: &pb.Subscription{Id: q.subscription, Topic: q.topic, TargetService: q.service, TargetMethod: "HandleNotification", TimeoutMs: 30000, RetryIntervalMs: 1000, RetryUnknown: true},
		OperationId:        q.topic + ".subscription", Reason: "dispatch device sync hints",
	})
	return err
}

func (q *Notifications[T]) Message(ctx context.Context, req *pb.DeliveryRequest) (*pb.Message, error) {
	msg := req.GetMessage()
	if rpc.HeadersFromContext(ctx).FromService != "mq" || req.GetSubscriptionId() != q.subscription || msg.GetTopic() != q.topic || msg.SchemaVersion != 1 || msg.EventId == "" {
		return nil, &rpc.RemoteError{Source: "mq", Code: int32(pb.ErrorCode_MQ_INVALID_ARGUMENT), Message: "invalid notification delivery"}
	}
	return msg, nil
}

func (q *Notifications[T]) publish(ctx context.Context, rows []T) ([]int, error) {
	events := make([]*pb.Message, 0, len(rows))
	for _, row := range rows {
		event, err := q.encode(row)
		if err != nil {
			return nil, err
		}
		event.Topic = q.topic
		event.SchemaVersion = 1
		events = append(events, event)
	}
	return PublishConfirmed(ctx, q.bus, events)
}

// Send runs after commit. Never repeat the business write on a lost MQ reply.
func (q *Notifications[T]) Send(ctx context.Context, rows []T, persist func(context.Context, *T) error) {
	if len(rows) == 0 {
		return
	}
	ctx = context.WithoutCancel(ctx)
	confirmed, err := q.publish(ctx, rows)
	if err == nil {
		return
	}
	slog.WarnContext(ctx, "deferred notification handoff", "topic", q.topic, "error", err)
	saved, cancel := context.WithTimeout(ctx, 3*time.Second)
	defer cancel()
	for i := range rows {
		if len(confirmed) > 0 && confirmed[0] == i {
			confirmed = confirmed[1:]
			continue
		}
		if e := persist(saved, &rows[i]); e != nil {
			slog.ErrorContext(ctx, "cannot persist unconfirmed notification", "topic", q.topic, "error", e)
		}
	}
	q.wake.Notify()
}

// Run also drains rows left by a previous deployment. The event IDs survive
// partial acknowledgements, concurrent recovery and ambiguous broker replies.
func (q *Notifications[T]) Run(ctx context.Context, load func(context.Context) ([]T, error), remove func(context.Context, *T) error) {
	subscribed := false
	q.wake.Run(ctx, q.topic, func(ctx context.Context) (bool, error) {
		if !subscribed {
			if err := q.subscribe(ctx); err != nil {
				return false, err
			}
			subscribed = true
		}
		rows, err := load(ctx)
		if err != nil || len(rows) == 0 {
			return false, err
		}
		confirmed, err := q.publish(ctx, rows)
		if err != nil {
			subscribed = false
		}
		for _, i := range confirmed {
			err = errors.Join(err, remove(ctx, &rows[i]))
		}
		return true, err
	})
}
