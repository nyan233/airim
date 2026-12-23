package client

import (
	"context"
	"errors"
	"slices"
	"sync/atomic"
	"testing"
	"testing/synctest"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

type notificationsBus struct {
	topic  *pb.Topic
	sub    *pb.Subscription
	events []string
	fail   atomic.Bool
}

func (b *notificationsBus) CreateTopic(_ context.Context, r *pb.AdminRequest) (*pb.AdminResponse, error) {
	b.topic = r.TopicConfig
	return &pb.AdminResponse{}, nil
}
func (b *notificationsBus) CreateSubscription(_ context.Context, r *pb.AdminRequest) (*pb.AdminResponse, error) {
	b.sub = r.SubscriptionConfig
	return &pb.AdminResponse{}, nil
}
func (b *notificationsBus) PublishBatch(_ context.Context, r *pb.PublishBatchRequest) (*pb.PublishBatchResponse, error) {
	res := new(pb.PublishBatchResponse)
	for _, m := range r.Messages {
		b.events = append(b.events, m.EventId)
		res.Results = append(res.Results, &pb.PublishResponse{Location: &pb.Location{Topic: m.Topic}})
	}
	if b.fail.Load() {
		return nil, errors.New("lost acknowledgement")
	}
	return res, nil
}

func TestNotificationRecoverySleepsWhenEmpty(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		ctx, cancel := context.WithCancel(t.Context())
		defer cancel()
		bus := new(notificationsBus)
		q := NewNotifications(bus, "contact", func(id string) (*pb.Message, error) { return &pb.Message{EventId: id}, nil })
		rows := []string{"legacy"}
		var reads atomic.Int32
		go q.Run(ctx, func(context.Context) ([]string, error) {
			reads.Add(1)
			return slices.Clone(rows), nil
		}, func(_ context.Context, id *string) error {
			rows = slices.DeleteFunc(rows, func(v string) bool { return v == *id })
			return nil
		})
		synctest.Wait()
		if !slices.Equal(bus.events, []string{"legacy"}) || len(rows) != 0 || bus.sub.TargetMethod != "HandleNotification" || bus.sub.Topic != bus.topic.Name || bus.sub.TargetService != "contact" {
			t.Fatal(rows, bus.events, bus.sub)
		}
		idle := reads.Load()
		time.Sleep(time.Hour)
		synctest.Wait()
		if reads.Load() != idle {
			t.Fatal("empty retry table was polled")
		}
		bus.fail.Store(true)
		q.Send(ctx, []string{"lost"}, func(_ context.Context, id *string) error { rows = append(rows, *id); return nil })
		synctest.Wait()
		if reads.Load() == idle {
			t.Fatal("no immediate retry")
		}
		bus.fail.Store(false)
		time.Sleep(3 * time.Second)
		synctest.Wait()
		if len(rows) != 0 || !slices.Equal(bus.events, []string{"legacy", "lost", "lost", "lost"}) {
			t.Fatal(rows, bus.events)
		}
		req := &pb.DeliveryRequest{SubscriptionId: bus.sub.Id, Message: &pb.Message{EventId: "lost", Topic: bus.sub.Topic, SchemaVersion: 1}}
		if _, err := q.Message(ctx, req); err == nil {
			t.Fatal("untrusted sender")
		}
		consumer := rpc.WithHeaders(ctx, rpc.Headers{FromService: "mq"})
		if _, err := q.Message(consumer, req); err != nil {
			t.Fatal(err)
		}
		req.SubscriptionId = "other"
		if _, err := q.Message(consumer, req); err == nil {
			t.Fatal("wrong subscription")
		}
	})
}

func TestRecoveryWaitsForOnlyKnownDeadline(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		ctx, cancel := context.WithCancel(t.Context())
		defer cancel()
		wake := make(OutboxWake, 1)
		var calls atomic.Int32
		go wake.RunAt(ctx, "test", func(context.Context) (time.Time, error) {
			if calls.Add(1) == 1 {
				return time.Now().Add(15 * time.Second), nil
			}
			return time.Time{}, nil
		})
		synctest.Wait()
		time.Sleep(14 * time.Second)
		synctest.Wait()
		if calls.Load() != 1 {
			t.Fatal("early wake", calls.Load())
		}
		time.Sleep(time.Hour)
		synctest.Wait()
		if calls.Load() != 2 {
			t.Fatal("unexpected polling", calls.Load())
		}
		wake.Notify()
		synctest.Wait()
		if calls.Load() != 3 {
			t.Fatal("missing commit notification")
		}
	})
}
