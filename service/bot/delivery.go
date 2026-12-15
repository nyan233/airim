package bot

import (
	"bytes"
	"context"
	"fmt"
	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
)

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
