package bot

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"log/slog"
	"time"

	db "github.com/nyan233/airim/infra/database"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/spaolacci/murmur3"
)

const (
	webhookTopic        = "bot.webhooks.v1"
	webhookSubscription = "bot-webhooks-v1"
	webhookBatchSize    = 100
	webhookPublishLease = 15 * time.Second
	// Keep the existing subscription configuration stable across upgrades.
	// The merchant only needs to acknowledge the POST.
	webhookTimeout  = 10 * time.Second
	callbackTimeout = 140 * time.Second
)

func subscribeWebhooks(ctx context.Context, bus mq.NotificationBus) error {
	_, err := bus.CreateTopic(ctx, &mqpb.AdminRequest{
		TopicConfig: &mqpb.Topic{Name: webhookTopic, Partitions: 1, Mode: mqpb.DeliveryMode_ORDERED, MaxInflightPerPartition: 1, MaxBytes: 256 << 20},
		OperationId: "bot.webhooks.topic.v1", Reason: "ordered merchant webhooks per bot",
	})
	if err != nil {
		return err
	}
	_, err = bus.CreateSubscription(ctx, &mqpb.AdminRequest{
		SubscriptionConfig: &mqpb.Subscription{
			Id: webhookSubscription, Topic: webhookTopic, TargetService: ServiceName, TargetMethod: "HandleWebhook",
			TimeoutMs: uint32(callbackTimeout.Milliseconds()), RetryIntervalMs: 1000, RetryUnknown: true,
		},
		OperationId: "bot.webhooks.subscription.v1", Reason: "dispatch merchant webhooks",
	})
	return err
}

// Only an opaque reference crosses MQ. Resolve credentials, installation,
// current permissions and any visible message in the consuming replica.
func webhookMessage(merchant int64, v *model.Delivery) *mqpb.Message {
	key := fmt.Sprintf("%d/%s", merchant, v.BotId)
	return &mqpb.Message{
		Topic: webhookTopic, EventId: v.EventId, EventType: v.EventType, SchemaVersion: 1,
		PartitionKey: key, Hash: murmur3.Sum64([]byte(key)), Payload: []byte(v.RecordKey),
	}
}

const claimWebhooks = `WITH picked AS (
	SELECT d.record_key, d.due_at_ms, b.merchant_id
	FROM bot_deliveries d JOIN bot_accounts b ON b.id = d.bot_id
	WHERE d.state = 'publishing' AND d.due_at_ms <= $1
	ORDER BY d.due_at_ms, d.record_key LIMIT $3 FOR UPDATE OF d SKIP LOCKED
), claimed AS (
	UPDATE bot_deliveries d SET due_at_ms = $2 FROM picked p
	WHERE d.record_key = p.record_key
	RETURNING d.record_key, d.event_id, d.event_type, d.bot_id, p.merchant_id, p.due_at_ms AS original_due
)
SELECT record_key, event_id, event_type, bot_id, merchant_id FROM claimed ORDER BY original_due, record_key`

// Only startup, a committed change, or a known lease deadline wakes recovery.
// Never send another merchant POST for a previously attempted delivery.
func (s *Server) recoverWebhooks(ctx context.Context) (time.Time, error) {
	more, err := s.publishWebhooks(ctx)
	if err != nil {
		return time.Time{}, err
	}
	if more {
		return time.Now(), nil
	}
	// A direct publisher can exit between reserving and publishing a batch.
	// An interrupted delivery may also be waiting for its original deadline.
	rows, err := s.db.QueryRaw(ctx, `SELECT d.due_at_ms,d.state FROM bot_deliveries d
        JOIN bot_accounts b ON b.id=d.bot_id
        WHERE d.state IN ('publishing','pending','sending','streaming')
        ORDER BY d.due_at_ms LIMIT 1`)
	if err != nil || len(rows.Rows) == 0 {
		return time.Time{}, err
	}
	v := rows.Rows[0].Values
	next := time.UnixMilli(v[0].GetIntegerValue())
	if time.Now().Before(next) {
		return next, nil
	}
	if v[1].GetTextValue() == "publishing" {
		// Another publisher may hold a row lock (SKIP LOCKED).
		return time.Now().Add(time.Second), nil
	}
	_, err = s.db.Raw(ctx, `UPDATE bot_deliveries
        SET state=CASE WHEN state='pending' AND attempts=0 THEN 'publishing' ELSE 'dropped' END,
            due_at_ms=0
        WHERE state IN ('pending','sending','streaming') AND due_at_ms <= ?`, nowMS())
	return time.Now(), err
}

func (s *Server) publishWebhooks(ctx context.Context) (bool, error) {
	now := time.Now()
	lease := now.Add(webhookPublishLease).UnixMilli()
	var messages []*mqpb.Message
	err := s.db.ScanRows(ctx, claimWebhooks, []any{now.UnixMilli(), lease, webhookBatchSize}, func(row *sql.Rows) error {
		var v model.Delivery
		var merchant int64
		if err := row.Scan(&v.RecordKey, &v.EventId, &v.EventType, &v.BotId, &merchant); err != nil {
			return err
		}
		messages = append(messages, webhookMessage(merchant, &v))
		return nil
	})
	if err != nil || len(messages) == 0 {
		return false, err
	}
	return len(messages) == webhookBatchSize, s.submitWebhooks(ctx, messages, lease)
}

func (s *Server) submitWebhooks(ctx context.Context, messages []*mqpb.Message, lease int64) error {
	ok, err := mq.PublishConfirmed(ctx, s.bus, messages)
	if len(ok) > 0 {
		keys := make([]string, 0, len(ok))
		for _, i := range ok {
			keys = append(keys, string(messages[i].Payload))
		}
		// A fast consumer may already have started or finished the request.
		_, e := s.db.Update(ctx, &model.Delivery{}, db.Set{"state": "queued", "due_at_ms": int64(0)},
			db.In("record_key", keys), eq("state", "publishing"), eq("due_at_ms", lease))
		if e != nil {
			return e
		}
	}
	return err
}

// HandleWebhook owns one hash until the entire HTTP response has been
// processed. Only pre-dispatch database errors are safe to redeliver.
func (s *Server) HandleWebhook(ctx context.Context, r *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
	m := r.GetMessage()
	if !isCaller(ctx, "mq") || r.GetSubscriptionId() != webhookSubscription || m.GetTopic() != webhookTopic {
		return &mqpb.DeliveryResponse{Status: &mqpb.Status{Source: ServiceName, Code: int32(mqpb.ErrorCode_MQ_INVALID_ARGUMENT), Message: "unexpected webhook source"}}, nil
	}
	ack := &mqpb.DeliveryResponse{Status: &mqpb.Status{}}
	if m.SchemaVersion != 1 || len(m.Payload) != 64 || m.Hash != murmur3.Sum64([]byte(m.PartitionKey)) {
		return ack, nil
	}
	v, err := db.First[model.Delivery](ctx, s.db, eq("record_key", string(m.Payload)))
	if err != nil {
		return nil, err
	}
	if v == nil || v.EventId != m.EventId || v.EventType != m.EventType {
		return ack, nil
	}
	switch v.State {
	case "publishing", "queued":
	case "sending", "streaming":
		// A lost RPC response may leave the original consumer running. Wait
		// for its terminal result without issuing another merchant request.
		if v.DueAtMs > nowMS() {
			return nil, errors.New("webhook still in progress")
		}
		_, err = s.db.Update(ctx, v, db.Set{"state": "dropped", "due_at_ms": int64(0)}, eq("record_key", v.RecordKey), eq("state", v.State), eq("due_at_ms", v.DueAtMs))
		return ack, err
	default:
		return ack, nil
	}
	v.DueAtMs = time.Now().Add(callbackTimeout).UnixMilli()
	res, err := s.db.Update(ctx, v, db.Set{"state": "sending", "attempts": v.Attempts + 1, "due_at_ms": v.DueAtMs},
		eq("record_key", v.RecordKey), eq("attempts", v.Attempts), db.In("state", []string{"publishing", "queued"}))
	if err != nil {
		return nil, err
	}
	if res.RowsAffected != 1 {
		return nil, errors.New("webhook claimed concurrently")
	}
	v.State = "sending"
	v.Attempts++
	start := time.Now()
	state, err := s.deliver(ctx, v)
	if err != nil {
		if denied(err) {
			state = "skipped"
		}
		slog.WarnContext(ctx, "bot webhook finished without delivery", "bot_id", v.BotId, "event_id", v.EventId, "state", state, "elapsed", time.Since(start))
	}
	// A timeout or a lost response may still have reached the merchant.
	// Never turn a result-write failure into another POST.
	finish, cancel := context.WithTimeout(context.WithoutCancel(ctx), 5*time.Second)
	defer cancel()
	_, err = s.db.Update(finish, v, db.Set{"state": state, "due_at_ms": int64(0)},
		eq("record_key", v.RecordKey), eq("state", v.State), eq("attempts", v.Attempts))
	if err != nil {
		s.webhookWake.Notify()
		slog.ErrorContext(ctx, "record bot webhook result", "event_id", v.EventId, "state", state, "error", err)
	}
	return ack, nil
}
