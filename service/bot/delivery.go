package bot

import (
	"bytes"
	"context"
	"fmt"
	"log/slog"
	"slices"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
)

type botBus interface {
	mq.BatchPublisher
	CreateTopic(context.Context, *mqpb.AdminRequest) (*mqpb.AdminResponse, error)
	CreateSubscription(context.Context, *mqpb.AdminRequest) (*mqpb.AdminResponse, error)
}

func (s *Server) Start(ctx context.Context) {
	go func() {
		for ctx.Err() == nil {
			if err := subscribeWebhooks(ctx, s.bus); err == nil {
				s.webhookWake.Run(ctx, webhookTopic, s.publishWebhooks)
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
	go s.expireDeliveries(ctx)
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

func (s *Server) deliveryTx(ctx context.Context, write func(*db.Tx) error) error {
	if err := s.db.Transact(ctx, false, write); err != nil {
		return err
	}
	s.webhookWake.Notify()
	return nil
}

func enqueue(ctx context.Context, tx *db.Tx, d destination, delivery model.Delivery) (*model.Delivery, bool, error) {
	// The transaction can be replayed. Never mutate the caller's idempotency key.
	v := &delivery
	if d.bot.WebhookUrl == "" {
		return nil, false, nil
	}
	v.RecordKey = digest(d.install.Id + "/" + v.RecordKey)
	old, err := db.First[model.Delivery](ctx, tx, eq("record_key", v.RecordKey))
	if err != nil {
		return nil, false, err
	}
	if old != nil {
		if !bytes.Equal(v.Payload, old.Payload) || v.ActorId != old.ActorId {
			return nil, false, conflict()
		}
		return old, false, nil
	}
	v.EventId = random("evt_")
	v.BotId = d.bot.Id
	v.InstallationId = d.install.Id
	v.MerchantEpoch = d.merchant.Epoch
	v.BotEpoch = d.bot.Epoch
	v.PermissionEpoch = d.install.Epoch
	v.State = "publishing"
	if v.DueAtMs == 0 {
		v.DueAtMs = nowMS()
	}
	if v.EventTime == 0 {
		v.EventTime = nowMS()
	}
	if v.Payload == nil {
		v.Payload = []byte{}
	}
	_, err = tx.Insert(ctx, v)
	return v, err == nil, err
}

func (s *Server) lifecycle(ctx context.Context, tx *db.Tx, b *model.Bot, m *model.Merchant, i *model.Installation, event string) error {
	_, _, err := enqueue(ctx, tx, destination{b, m, i}, model.Delivery{RecordKey: fmt.Sprintf("config/%d", i.Epoch), EventType: event})
	return err
}

// PublishMessage receives committed references directly from Message. Prepare
// the recipients now, then read the source exactly once at webhook delivery.
func (s *Server) PublishMessage(ctx context.Context, r *pb.PublishMessageRequest) (*pb.PublishMessageResponse, error) {
	if !isCaller(ctx, "message") {
		return nil, forbidden()
	}
	e := r.GetEvent()
	if e.GetMsgId() <= 0 || e.GetSenderId() <= 0 || (e.GroupId == "" && e.PeerId <= 0) {
		return nil, invalid("invalid message reference")
	}
	ok := &pb.PublishMessageResponse{}
	target := e.SenderId
	if e.GroupId != "" {
		target = 0
	}
	switch r.Kind {
	case pb.PublishMessageRequest_STREAM_CANCELLED:
		if e.BotUserId <= 0 {
			return nil, invalid("missing stream owner")
		}
		return ok, s.revokeReply(ctx, e.BotUserId, e.SenderId, "", s.streamID(e.BotUserId, target, e.GroupId, e.MsgId))
	case pb.PublishMessageRequest_NEW, pb.PublishMessageRequest_REVOKED:
	default:
		return nil, invalid("unknown message event")
	}
	var rows []model.Installation
	if err := s.db.Select(ctx, &rows, db.Query{Where: []db.Where{eq("target_id", target), eq("group_id", e.GroupId), eq("active", true)}}); err != nil {
		return nil, err
	}
	var batch []*mqpb.Message
	lease := time.Now().Add(webhookPublishLease).UnixMilli()
	for j := range rows {
		m, err := s.prepareMessageWebhook(ctx, r, &rows[j], lease)
		if err != nil {
			return nil, err
		}
		if m == nil {
			continue
		}
		batch = append(batch, m)
		if len(batch) == webhookBatchSize {
			if err := s.submitWebhooks(ctx, batch, lease); err != nil {
				return nil, err
			}
			batch = nil
			lease = time.Now().Add(webhookPublishLease).UnixMilli()
		}
	}
	if len(batch) > 0 {
		if err := s.submitWebhooks(ctx, batch, lease); err != nil {
			return nil, err
		}
	}
	return ok, nil
}

func (s *Server) prepareMessageWebhook(ctx context.Context, r *pb.PublishMessageRequest, i *model.Installation, lease int64) (*mqpb.Message, error) {
	e := r.Event
	if i.Mode == int64(pb.ReceiveMode_NONE) || e.MsgId <= i.Boundary {
		return nil, nil
	}
	b, m, err := liveBot(ctx, s.db, i.BotId)
	if denied(err) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	if b.WebhookUrl == "" || b.UserId == e.SenderId || (e.GroupId == "" && e.PeerId != b.UserId) {
		return nil, nil
	}
	d := destination{b, m, i}
	key := fmt.Sprintf("message/%d", e.MsgId)
	v := model.Delivery{RecordKey: key, MsgId: e.MsgId, ActorId: e.SenderId, EventTime: e.SentAtMs, DueAtMs: lease}
	if r.Kind == pb.PublishMessageRequest_REVOKED {
		old, err := db.First[model.Delivery](ctx, s.db, eq("record_key", digest(i.Id+"/"+key)))
		if err != nil {
			return nil, err
		}
		if old == nil {
			return nil, nil
		}
		if err := s.revokeReply(ctx, b.UserId, old.ActorId, old.EventId, ""); err != nil {
			return nil, err
		}
		if old.Attempts == 0 || old.State == "skipped" {
			return nil, nil
		}
		v.EventType = "message.revoked"
		v.RecordKey += "/revoke"
		v.EventTime = nowMS()
	} else {
		v.EventType = messageEventType(d, slices.Contains(r.MentionedUserIds, b.UserId))
		if v.EventType == "" {
			return nil, nil
		}
	}
	// The recovery worker may submit this reference only after the lease
	// expires. The usual path publishes directly after this transaction.
	var pending *model.Delivery
	var created bool
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		var insertErr error
		pending, created, insertErr = enqueue(ctx, tx, d, v)
		return insertErr
	})
	if err != nil || !created {
		return nil, err
	}
	if r.Kind == pb.PublishMessageRequest_NEW {
		if err := s.grantReply(ctx, d, pending); err != nil {
			return nil, err
		}
	}
	return webhookMessage(m.Id, pending), nil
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
	for _, n := range e.Content.GetRichText().GetNodes() {
		if n.MentionUserId == d.bot.UserId {
			return messageEventType(d, true)
		}
	}
	return messageEventType(d, false)
}

func messageEventType(d destination, mentioned bool) string {
	mode := pb.ReceiveMode(d.install.Mode)
	if mentioned && (mode == pb.ReceiveMode_MENTION || mode == pb.ReceiveMode_ALL) {
		return "message.mentioned"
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

// Old deployments kept pending retries in PG. Only hand off events that have
// never been attempted. An interrupted POST is terminal, even after a restart.
func (s *Server) expireDeliveries(ctx context.Context) {
	tick := time.NewTicker(time.Minute)
	defer tick.Stop()
	for ctx.Err() == nil {
		if _, err := s.db.Raw(ctx, `UPDATE bot_deliveries
			SET state = CASE WHEN state = 'pending' AND attempts = 0 THEN 'publishing' ELSE 'dropped' END,
				due_at_ms = 0
			WHERE state IN ('pending', 'sending', 'streaming') AND due_at_ms <= $1`, nowMS()); err != nil {
			slog.WarnContext(ctx, "expire interrupted bot deliveries", "error", err)
		}
		s.finishStaleReplies(ctx)
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
		}
	}
}

func (s *Server) deliver(ctx context.Context, v *model.Delivery) (string, error) {
	ctx, cancel := context.WithTimeout(ctx, webhookTimeout)
	defer cancel()
	if v.EventType == "installation.removed" {
		b, m, err := liveBot(ctx, s.db, v.BotId)
		if err != nil {
			return "dropped", err
		}
		if b.Epoch != v.BotEpoch || m.Epoch != v.MerchantEpoch {
			return "skipped", nil
		}
		return s.webhook(ctx, destination{b, m, &model.Installation{Id: v.InstallationId}}, v, nil)
	}
	d, err := s.destination(ctx, v.InstallationId)
	if err != nil {
		return "dropped", err
	}
	if !d.matches(v.BotEpoch, v.MerchantEpoch, v.PermissionEpoch) {
		return "skipped", nil
	}
	var entry *msg.Entry
	if v.EventType == "message.received" || v.EventType == "message.mentioned" {
		var event string
		entry, event, err = s.visible(ctx, d, v)
		if err != nil {
			return "dropped", err
		}
		if event != v.EventType {
			return "skipped", nil
		}
	} else if strings.HasPrefix(v.EventType, "interaction.") {
		if err = s.checkInteraction(ctx, d, v.ActorId); err != nil {
			return "dropped", err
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
	// Only legacy failed records support an explicit admin resubmission.
	// Dropped webhooks are terminal and can never be requeued here.
	result, err := s.db.Update(ctx, v, db.Set{"state": "publishing", "due_at_ms": nowMS()}, eq("record_key", v.RecordKey), eq("state", "failed"), eq("attempts", v.Attempts))
	if err != nil {
		return nil, err
	}
	if result.RowsAffected != 1 {
		return nil, conflict()
	}
	s.webhookWake.Notify()
	return &pb.DeliveriesResponse{Deliveries: []*pb.Delivery{{EventId: v.EventId, EventType: v.EventType, State: "publishing", Attempts: v.Attempts, EventTimeMs: v.EventTime}}}, nil
}
