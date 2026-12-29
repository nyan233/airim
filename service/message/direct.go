package message

import (
	"context"
	"errors"
	"log/slog"
	"strconv"
	"strings"
	"sync/atomic"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/metrics"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	"github.com/spaolacci/murmur3"
	"google.golang.org/protobuf/proto"
)

const (
	legacyGroupPushTopic = "message.group.push.v1"
	groupPushTopic       = "message.group.push.v2"
	legacyPushTopic      = "message.private.push.v1"
	recipientPushTopic   = "message.private.push.v2"
	pushTopic            = "message.private.push.v3"
	pushSubscription     = "message-private-push-v3"
	pushBatchSize        = 500
)

type pushBus interface {
	CreateTopic(context.Context, *mqpb.AdminRequest) (*mqpb.AdminResponse, error)
	CreateSubscription(context.Context, *mqpb.AdminRequest) (*mqpb.AdminResponse, error)
	PublishBatch(context.Context, *mqpb.PublishBatchRequest) (*mqpb.PublishBatchResponse, error)
}

type directDelivery struct {
	bus                                                         pushBus
	wake                                                        chan struct{}
	published, deferred, lost, consumed, notifications, retried atomic.Uint64
}

// Only message.new carries an entry. The full device projection is made
// at dispatch time, not from the sending device's filtered Send response.
type directHint struct {
	eventID, kind, groupID                 string
	senderName, groupName                  string
	userID, peerID, convID, msgID, blockID int64
	excludeDeviceID                        string
	entry                                  *pb.Entry
}
type directHints []directHint

func (q *directDelivery) subscribe(ctx context.Context) error {
	return q.configure(ctx, pushTopic, pushSubscription, "HandlePrivatePush", "message.private.push", "v3")
}
func (q *directDelivery) configure(ctx context.Context, topic, subscription, method, prefix, version string) error {
	// New topic identities keep ordered streams separate from concurrent
	// legacy hints. MQ fingerprints the complete registration, including Reason.
	_, err := q.bus.CreateTopic(ctx, &mqpb.AdminRequest{
		TopicConfig: &mqpb.Topic{Name: topic, Partitions: 1, Mode: mqpb.DeliveryMode_ORDERED, MaxInflightPerPartition: 1, SyncMode: mqpb.SyncMode_ASYNC, MaxBytes: 8 << 30},
		OperationId: prefix + ".topic." + version, Reason: "ordered conversation events with committed entries",
	})
	if err != nil {
		return err
	}
	_, err = q.bus.CreateSubscription(ctx, &mqpb.AdminRequest{
		SubscriptionConfig: &mqpb.Subscription{Id: subscription, Topic: topic, TargetService: ServiceName, TargetMethod: method, TimeoutMs: 10000, RetryIntervalMs: 250, BatchSize: pushBatchSize, RetryUnknown: true},
		OperationId:        prefix + ".subscription." + version, Reason: "dispatch committed entries by conversation",
	})
	return err
}

func privateHash(a, b int64) uint64 {
	return murmur3.Sum64([]byte(key(min(a, b), max(a, b))))
}

func (h directHint) event() (*mqpb.Message, error) {
	hint := &pb.NotificationHint{GroupId: h.groupID, PeerId: h.peerID, MsgId: h.msgID}
	if h.kind == "message.new" {
		hint.ExcludeDeviceId = h.excludeDeviceID
		hint.PushSenderName, hint.PushGroupName = h.senderName, h.groupName
		if h.entry == nil {
			return nil, errors.New("missing committed message entry")
		}
		if h.groupID != "" {
			hint.Entries = []*pb.Entry{h.entry}
		} else {
			hint.Updates = []*pb.ConversationUpdate{{ConversationId: h.convID, PeerId: h.peerID, LastMsgId: h.msgID, Entries: []*pb.Entry{h.entry}}}
		}
	}
	if h.kind == blockWritten {
		hint.BlockId = proto.Int64(h.blockID)
	}
	payload, err := proto.Marshal(hint)
	if err != nil {
		return nil, err
	}
	partitionKey, topic, hash := strconv.FormatInt(h.userID, 10), pushTopic, privateHash(h.userID, h.peerID)
	if h.groupID != "" {
		partitionKey, topic, hash = h.groupID, groupPushTopic, murmur3.Sum64([]byte(h.groupID))
	}
	return &mqpb.Message{Hash: hash, EventId: strings.ReplaceAll(h.eventID, ":", "-"), Topic: topic, PartitionKey: partitionKey, EventType: h.kind, SchemaVersion: 2, Payload: payload}, nil
}

// The DB may rerun the callback. Publish only the committed attempt, even
// when an idempotent retry found an existing message and produced no events.
func (s *Server) writeWithHints(ctx context.Context, write func(*db.Tx, *directHints) error) error {
	var hints directHints
	err := s.db.Transact(ctx, false, func(tx *db.Tx) error {
		hints = hints[:0]
		return write(tx, &hints)
	})
	if err != nil {
		return err
	}
	for len(hints) > 0 {
		n := min(100, len(hints))
		req := &mqpb.PublishBatchRequest{}
		for _, h := range hints[:n] {
			m, err := h.event()
			if err != nil {
				s.direct.lost.Add(1)
				slog.ErrorContext(ctx, "encode message hint", "error", err)
				continue
			}
			req.Messages = append(req.Messages, m)
		}
		hints = hints[n:]
		if len(req.Messages) > 0 {
			s.handoff(context.WithoutCancel(ctx), req)
		}
	}
	return nil
}

// PublishBatch is not atomic. Keep precisely the unconfirmed events and
// reuse their stable IDs on ambiguous outcomes.
func (q *directDelivery) publish(ctx context.Context, req *mqpb.PublishBatchRequest) ([]*mqpb.Message, error) {
	attempt, cancel := context.WithTimeout(ctx, 2*time.Second)
	defer cancel()
	res, err := q.bus.PublishBatch(attempt, req)
	if err != nil {
		return req.Messages, err
	}
	if len(res.GetResults()) != len(req.Messages) {
		return req.Messages, errors.New("incomplete MQ publish response")
	}
	var failed []*mqpb.Message
	for i, r := range res.Results {
		if r.GetLocation() == nil || r.Location.Topic != req.Messages[i].Topic || r.RPCError() != nil {
			failed = append(failed, req.Messages[i])
			err = r.RPCError()
			if err == nil {
				err = errors.New("missing MQ publish location")
			}
		}
	}
	q.published.Add(uint64(len(req.Messages) - len(failed)))
	return failed, err
}

func (s *Server) handoff(ctx context.Context, req *mqpb.PublishBatchRequest) {
	failed, err := s.direct.publish(ctx, req)
	if len(failed) == 0 {
		return
	}
	// Avoid a second database write on healthy traffic. Only an unavailable
	// MQ or a partial result needs a durable retry record.
	slog.WarnContext(ctx, "message push handoff deferred", "events", len(failed), "error", err)
	retry, cancel := context.WithTimeout(ctx, 2*time.Second)
	defer cancel()
	data, err := proto.Marshal(&mqpb.PublishBatchRequest{Messages: failed})
	if err == nil {
		_, err = s.db.Insert(retry, &model.PushRetry{Id: failed[0].EventId, Payload: data})
	}
	if err != nil {
		s.direct.lost.Add(uint64(len(failed)))
		slog.ErrorContext(ctx, "could not persist unpublished message hints", "events", len(failed), "error", err)
		return
	}
	s.direct.deferred.Add(uint64(len(failed)))
	select {
	case s.direct.wake <- struct{}{}:
	default:
	}
}

func (s *Server) flushPushRetries(ctx context.Context) error {
	n := uint32(64)
	for ctx.Err() == nil {
		var rows []model.PushRetry
		if err := s.db.Select(ctx, &rows, db.Query{Order: []db.Order{{Column: "id"}}, Limit: &n}); err != nil {
			return err
		}
		for _, r := range rows {
			req := new(mqpb.PublishBatchRequest)
			if err := proto.Unmarshal(r.Payload, req); err != nil {
				return err
			}
			if _, err := s.direct.publish(ctx, req); err != nil {
				return err
			}
			if _, err := s.db.Delete(ctx, &r, eq("id", r.Id)); err != nil {
				return err
			}
		}
		if len(rows) < int(n) {
			return nil
		}
	}
	return ctx.Err()
}

// Bootstrap and recover once on restart. Wake only after a failed handoff.
// Losing or coalescing a wakeup does not lose any queued event.
func (s *Server) recoverPush(ctx context.Context) {
	subscribed := false
	for ctx.Err() == nil {
		var err error
		if !subscribed {
			setup, cancel := context.WithTimeout(ctx, 5*time.Second)
			err = s.direct.subscribe(setup)
			if err == nil {
				err = s.direct.configure(setup, groupPushTopic, "message-group-push-v2", "HandleGroupPush", "message.group.push", "v2")
			}
			cancel()
			subscribed = err == nil
		}
		if err == nil {
			err = s.flushPushRetries(ctx)
		}
		if err != nil {
			if ctx.Err() != nil {
				return
			}
			slog.WarnContext(ctx, "recover message push", "error", err)
			select {
			case <-ctx.Done():
				return
			case <-time.After(2 * time.Second):
			}
			continue
		}
		select {
		case <-ctx.Done():
			return
		case <-s.direct.wake:
		}
	}
}

func (q *directDelivery) register(ctx context.Context) {
	metrics.Register(ctx,
		metrics.Counter("message_push_published_total", "Private events accepted by MQ including retries.", func() float64 { return float64(q.published.Load()) }),
		metrics.Counter("message_push_deferred_total", "Private events saved for MQ retry.", func() float64 { return float64(q.deferred.Load()) }),
		metrics.Counter("message_push_lost_total", "Private events neither published nor saved for retry.", func() float64 { return float64(q.lost.Load()) }),
		metrics.Counter("message_push_consumed_total", "Private events received including retries.", func() float64 { return float64(q.consumed.Load()) }),
		metrics.Counter("message_push_notifications_total", "User notifications after merging.", func() float64 { return float64(q.notifications.Load()) }),
		metrics.Counter("message_push_retry_total", "Private events returned for retry.", func() float64 { return float64(q.retried.Load()) }),
	)
}
