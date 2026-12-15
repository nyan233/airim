package bot

import (
	"bytes"
	"context"
	"fmt"
	"log/slog"
	"os"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/service/database/client"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

const topic = "bot.messages"
const subscription = "bot-handler"

func (s *Server) Start(ctx context.Context) {
	go func() {
		bus := mq.NewClient(os.Getenv("AIRIM_MQ_ADDR"))
		for ctx.Err() == nil {
			if err := subscribe(ctx, bus); err == nil {
				return
			} else {
				slog.WarnContext(ctx, "bot subscription unavailable", "error", err)
			}
			select {
			case <-ctx.Done():
				return
			case <-time.After(5 * time.Second):
			}
		}
	}()
	go s.worker(ctx)
}

func subscribe(ctx context.Context, bus *mq.Client) error {
	_, err := bus.CreateTopic(ctx, &mqpb.AdminRequest{
		TopicConfig: &mqpb.Topic{Name: topic, Partitions: 8, Mode: mqpb.DeliveryMode_ORDERED, MaxInflightPerPartition: 1, MaxBytes: 268435456},
		OperationId: "bot.messages.create.v1",
		Reason:      "message notifications for installed bots",
	})
	if err != nil {
		return err
	}
	_, err = bus.CreateSubscription(ctx, &mqpb.AdminRequest{
		SubscriptionConfig: &mqpb.Subscription{Id: subscription, Topic: topic, TargetService: "bot", TargetMethod: "HandleMessage", TimeoutMs: 10000, RetryIntervalMs: 1000},
		OperationId:        "bot.handler.create.v1",
		Reason:             "dispatch bot events",
	})
	return err
}

func (s *Server) ListDeliveries(ctx context.Context, r *pb.ManageRequest) (*pb.DeliveriesResponse, error) {
	b, _, err := s.owned(ctx, r.SessionToken, r.BotId)
	if err != nil {
		return nil, err
	}
	return s.deliveryList(ctx, b.Id)
}

func (s *Server) deliveryList(ctx context.Context, botID string) (*pb.DeliveriesResponse, error) {
	var rows []model.Delivery
	limit := uint32(100)
	err := s.db.Select(ctx, &rows, db.Query{Where: []db.Where{eq("bot_id", botID)}, Order: []db.Order{{Column: "event_time", Descending: true}}, Limit: &limit})
	if err != nil {
		return nil, err
	}
	out := &pb.DeliveriesResponse{}
	for _, v := range rows {
		out.Deliveries = append(out.Deliveries, &pb.Delivery{EventId: v.EventId, EventType: v.EventType, State: v.State, Attempts: v.Attempts, EventTimeMs: v.EventTime})
	}
	return out, nil
}

func enqueue(ctx context.Context, tx *db.Tx, d destination, v *model.Delivery) (string, error) {
	if d.bot.WebhookUrl == "" {
		return "", nil
	}
	v.RecordKey = digest(d.install.Id + "/" + v.RecordKey)
	old, err := db.First[model.Delivery](ctx, tx, eq("record_key", v.RecordKey))
	if err != nil {
		return "", err
	}
	if old != nil {
		if !bytes.Equal(v.Payload, old.Payload) || v.ActorId != old.ActorId {
			return "", conflict()
		}
		return old.EventId, nil
	}
	v.EventId = random("evt_")
	v.BotId = d.bot.Id
	v.InstallationId = d.install.Id
	v.MerchantEpoch = d.merchant.Epoch
	v.BotEpoch = d.bot.Epoch
	v.PermissionEpoch = d.install.Epoch
	v.State = "pending"
	v.DueAtMs = nowMS()
	if v.EventTime == 0 {
		v.EventTime = v.DueAtMs
	}
	if v.Payload == nil {
		v.Payload = []byte{}
	}
	_, err = tx.Insert(ctx, v)
	return v.EventId, err
}

func (s *Server) lifecycle(ctx context.Context, tx *db.Tx, b *model.Bot, m *model.Merchant, i *model.Installation, event string) error {
	_, err := enqueue(ctx, tx, destination{b, m, i}, &model.Delivery{RecordKey: fmt.Sprintf("config/%d", i.Epoch), EventType: event})
	return err
}

func (s *Server) HandleMessage(ctx context.Context, r *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
	wire := r.GetMessage()
	if !isCaller(ctx, "mq") || r.SubscriptionId != subscription || wire.GetTopic() != topic || wire.SchemaVersion != 1 {
		return &mqpb.DeliveryResponse{Status: &mqpb.Status{Code: int32(mqpb.ErrorCode_MQ_INVALID_ARGUMENT), Message: "unexpected message source"}}, nil
	}
	ok := &mqpb.DeliveryResponse{Status: &mqpb.Status{}}
	e := &msg.BotEvent{}
	if proto.Unmarshal(wire.Payload, e) != nil || e.MsgId <= 0 || e.SenderId <= 0 {
		return ok, nil
	}
	target := e.SenderId
	if e.GroupId != "" {
		target = 0
	}
	if wire.EventType == "stream.cancelled" {
		// The consumer and the HTTP reader may be on different replicas.
		k := streamKey(e.BotUserId, target, e.GroupId, e.MsgId)
		_, err := s.db.Update(ctx, &model.Delivery{}, db.Set{"state": "cancelled"}, eq("stream_key", k), eq("state", "streaming"))
		return ok, err
	}
	if wire.EventType != "message.new" && wire.EventType != "message.revoked" {
		return ok, nil
	}
	var rows []model.Installation
	if err := s.db.Select(ctx, &rows, db.Query{Where: []db.Where{eq("target_id", target), eq("group_id", e.GroupId), eq("active", true)}}); err != nil {
		return nil, err
	}
	for j := range rows {
		i := &rows[j]
		if i.Mode == int64(pb.ReceiveMode_NONE) || e.MsgId <= i.Boundary {
			continue
		}
		b, m, err := liveBot(ctx, s.db, i.BotId)
		if denied(err) {
			continue
		}
		if err != nil {
			return nil, err
		}
		if e.GroupId == "" && e.PeerId != b.UserId {
			continue
		}
		d := destination{b, m, i}
		key := fmt.Sprintf("message/%d", e.MsgId)
		v := &model.Delivery{RecordKey: key, MsgId: e.MsgId, ActorId: e.SenderId, EventTime: e.SentAtMs}
		if wire.EventType == "message.revoked" {
			old, err := db.First[model.Delivery](ctx, s.db, eq("record_key", digest(i.Id+"/"+key)))
			if err != nil {
				return nil, err
			}
			if old == nil || old.Attempts == 0 || old.State == "skipped" {
				continue
			}
			v.EventType = wire.EventType
			v.RecordKey += "/revoke"
			v.EventTime = nowMS()
		} else {
			_, event, err := s.visible(ctx, d, v)
			if denied(err) {
				continue
			}
			if err != nil {
				return nil, err
			}
			if event == "" {
				continue
			}
			v.EventType = event
		}
		err = s.db.Transact(ctx, false, func(tx *db.Tx) error { _, err := enqueue(ctx, tx, d, v); return err })
		if err != nil {
			return nil, err
		}
	}
	return ok, nil
}

func receiveEvent(d destination, e *msg.Entry) string {
	if e == nil || e.RevokedAtMs != 0 || e.MsgId <= d.install.Boundary || e.Content == nil || e.SenderId == d.bot.UserId {
		return ""
	}
	switch e.Kind {
	case msg.Kind_KIND_TEXT, msg.Kind_KIND_IMAGE, msg.Kind_KIND_AUDIO, msg.Kind_KIND_VIDEO, msg.Kind_KIND_FILE, msg.Kind_KIND_LINK, msg.Kind_KIND_RICH_TEXT:
	default:
		return ""
	}
	mode := pb.ReceiveMode(d.install.Mode)
	if mode != pb.ReceiveMode_MENTION && mode != pb.ReceiveMode_ALL {
		return ""
	}
	for _, n := range e.Content.GetRichText().GetNodes() {
		if n.MentionUserId == d.bot.UserId {
			return "message.mentioned"
		}
	}
	if mode == pb.ReceiveMode_ALL && d.bot.CanReadAll {
		return "message.received"
	}
	return ""
}

func (s *Server) visible(ctx context.Context, d destination, v *model.Delivery) (*msg.Entry, string, error) {
	r, err := s.messages.GetBotVisibleMessage(ctx, &msg.BotEvent{
		BotUserId: d.bot.UserId,
		PeerId:    d.bot.UserId,
		GroupId:   d.install.GroupId,
		MsgId:     v.MsgId,
		SenderId:  v.ActorId,
	})
	if err != nil {
		return nil, "", err
	}
	return r.Message, receiveEvent(d, r.Message), nil
}

// Only one worker can replace a given lease. Expired leases are retryable,
// retaining the original event ID and idempotency key.
func (s *Server) worker(ctx context.Context) {
	slots := make(chan struct{}, 16)
	tick := time.NewTicker(200 * time.Millisecond)
	defer tick.Stop()
	sweep := time.NewTicker(time.Minute)
	defer sweep.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-sweep.C:
			// An accepted SSE response may not be replayed after a crash.
			if _, err := s.db.Update(ctx, &model.Delivery{}, db.Set{"state": "failed"}, eq("state", "streaming"), db.Where{
				Column:     "due_at_ms",
				Comparison: db.LessOrEqual,
				Value:      nowMS(),
			}); err != nil {
				slog.WarnContext(ctx, "expire bot deliveries", "error", err)
			}
		case <-tick.C:
		}
		limit := uint32(cap(slots) - len(slots))
		if limit == 0 {
			continue
		}
		var rows []model.Delivery
		err := s.db.Select(ctx, &rows, db.Query{
			Where: []db.Where{eq("state", "pending"), {Column: "due_at_ms", Comparison: db.LessOrEqual, Value: nowMS()}},
			Order: []db.Order{{Column: "due_at_ms"}},
			Limit: &limit,
		})
		if err != nil {
			slog.WarnContext(ctx, "bot delivery scan", "error", err)
			continue
		}
		for _, v := range rows {
			lease := nowMS() + int64((3*time.Minute)/time.Millisecond)
			res, e := s.db.Update(ctx, &v, db.Set{"due_at_ms": lease, "attempts": v.Attempts + 1}, eq("record_key", v.RecordKey), eq("due_at_ms", v.DueAtMs), eq("state", "pending"))
			if e != nil || res.RowsAffected != 1 {
				continue
			}
			v.Attempts++
			v.DueAtMs = lease
			slots <- struct{}{}
			go func() {
				defer func() { <-slots }()
				state, e := s.deliver(ctx, &v)
				due := int64(0)
				if e != nil {
					if denied(e) {
						state = "skipped"
					} else if state == "pending" && v.Attempts < 6 {
						due = nowMS() + (1000 << uint(v.Attempts-1))
					} else {
						state = "failed"
					}
					slog.WarnContext(ctx, "bot delivery incomplete", "event_id", v.EventId, "state", state)
				}
				_, e = s.db.Update(ctx, &v, db.Set{"state": state, "due_at_ms": due}, eq("record_key", v.RecordKey), eq("due_at_ms", lease), eq("state", v.State))
				if e != nil {
					slog.WarnContext(ctx, "bot delivery result", "error", e)
				}
			}()
		}
	}
}

func (s *Server) deliver(ctx context.Context, v *model.Delivery) (string, error) {
	ctx, cancel := context.WithTimeout(ctx, 2*time.Minute)
	defer cancel()
	if v.EventType == "installation.removed" {
		b, m, err := liveBot(ctx, s.db, v.BotId)
		if err != nil {
			return "pending", err
		}
		if b.Epoch != v.BotEpoch || m.Epoch != v.MerchantEpoch {
			return "skipped", nil
		}
		return s.webhook(ctx, destination{b, m, &model.Installation{Id: v.InstallationId}}, v, nil)
	}
	d, err := s.destination(ctx, v.InstallationId)
	if err != nil {
		return "pending", err
	}
	if !d.matches(v.BotEpoch, v.MerchantEpoch, v.PermissionEpoch) {
		return "skipped", nil
	}
	var entry *msg.Entry
	if v.EventType == "message.received" || v.EventType == "message.mentioned" {
		var event string
		entry, event, err = s.visible(ctx, d, v)
		if err != nil {
			return "pending", err
		}
		if event != v.EventType {
			return "skipped", nil
		}
	} else if strings.HasPrefix(v.EventType, "interaction.") {
		if err = s.checkInteraction(ctx, d, v.ActorId); err != nil {
			return "pending", err
		}
	}
	return s.webhook(ctx, d, v, entry)
}

func (s *Server) AdminListDeliveries(ctx context.Context, req *pb.AdminRequest) (*pb.DeliveriesResponse, error) {
	if !isCaller(ctx, "admin") {
		return nil, forbidden()
	}
	if _, err := findBot(ctx, s.db, req.BotId); err != nil {
		return nil, err
	}
	return s.deliveryList(ctx, req.BotId)
}

func (s *Server) AdminRetryDelivery(ctx context.Context, req *pb.AdminRequest) (*pb.DeliveriesResponse, error) {
	if !isCaller(ctx, "admin") {
		return nil, forbidden()
	}
	b, m, err := liveBot(ctx, s.db, req.BotId)
	if err != nil {
		return nil, err
	}
	v, err := db.First[model.Delivery](ctx, s.db, eq("bot_id", b.Id), eq("event_id", req.EventId))
	if err != nil {
		return nil, err
	}
	if v == nil {
		return nil, notFound()
	}
	if v.StreamKey != "" || v.State != "failed" || b.Epoch != v.BotEpoch || m.Epoch != v.MerchantEpoch {
		return nil, conflict()
	}
	// Normal dispatch revalidates the source and installation before the retry.
	result, err := s.db.Update(ctx, v, db.Set{"state": "pending", "due_at_ms": nowMS()}, eq("record_key", v.RecordKey), eq("state", "failed"), eq("attempts", v.Attempts))
	if err != nil {
		return nil, err
	}
	if result.RowsAffected != 1 {
		return nil, conflict()
	}
	return &pb.DeliveriesResponse{Deliveries: []*pb.Delivery{{EventId: v.EventId, EventType: v.EventType, State: "pending", Attempts: v.Attempts, EventTimeMs: v.EventTime}}}, nil
}
