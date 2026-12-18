package message

import (
	"context"
	"fmt"
	"log/slog"
	"os"
	"time"

	db "github.com/nyan233/airim/infra/database"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

// Keep content out of the queue. Delivery resolves the reference against
// the current message and permissions, including revocation.
func enqueueBotEvent(ctx context.Context, tx *db.Tx, t conversationTarget, row *model.Meta, event string) error {
	if os.Getenv("AIRIM_BOT_EVENTS") == "off" {
		return nil
	}
	raw, err := proto.Marshal(&pb.BotEvent{BotUserId: row.SenderId, SenderId: t.owner, PeerId: t.peer, GroupId: t.group, MsgId: row.MsgId, SentAtMs: row.SentAtMs})
	if err != nil {
		return err
	}
	id := fmt.Sprintf("m%d-%d-%s", row.ConversationId, row.MsgId, event)
	msg := &mqpb.Message{
		Topic:         "bot.messages",
		EventType:     event,
		EventId:       id,
		PartitionKey:  fmt.Sprint(row.ConversationId),
		Hash:          uint64(row.ConversationId), // ordered independently for each conversation
		Payload:       raw,
		SchemaVersion: 1,
		Headers:       mq.CaptureHeaders(ctx),
	}
	body, err := proto.Marshal(msg)
	if err != nil {
		return err
	}
	_, err = tx.Insert(ctx, &model.BotEvent{RecordKey: id, EventType: event, Payload: body, DueAtMs: time.Now().UnixMilli()})
	return err
}

func (s *Server) publishBotEvents(ctx context.Context) {
	if os.Getenv("AIRIM_BOT_EVENTS") == "off" {
		return
	}
	bus := mq.NewClient(os.Getenv("AIRIM_MQ_ADDR"))
	delay := 200 * time.Millisecond
	for ctx.Err() == nil {
		select {
		case <-ctx.Done():
			return
		case <-time.After(delay):
		}
		err := s.publishBatch(ctx, bus)
		if err != nil {
			if delay < 5*time.Second {
				slog.WarnContext(ctx, "publish bot events", "error", err)
			}
			delay = 5 * time.Second
		} else {
			delay = 200 * time.Millisecond
		}
	}
}

func (s *Server) publishBatch(ctx context.Context, bus *mq.Client) error {
	var rows []model.BotEvent
	n := uint32(64)
	if err := s.db.Select(ctx, &rows, db.Query{Order: []db.Order{{Column: "due_at_ms"}, {Column: "record_key"}}, Limit: &n}); err != nil {
		return err
	}
	for _, r := range rows {
		m := &mqpb.Message{}
		if err := proto.Unmarshal(r.Payload, m); err != nil {
			return err
		}
		origin, err := mq.RestoreMessageContext(ctx, m)
		if err != nil {
			return err
		}
		attempt, cancel := context.WithTimeout(origin, 5*time.Second)
		_, err = bus.Publish(attempt, &mqpb.PublishRequest{Message: m})
		cancel()
		if err != nil {
			return err
		}
		if _, err = s.db.Delete(ctx, &r, eq("record_key", r.RecordKey)); err != nil {
			return err
		}
	}
	return nil
}

func (s *Server) GetConversationBoundary(ctx context.Context, req *pb.BotEvent) (*pb.BoundaryResponse, error) {
	t, err := s.botTarget(ctx, req.GetBotUserId(), req.GetPeerId(), req.GetGroupId())
	if err != nil {
		return nil, err
	}
	c, err := t.find(ctx, s.db)
	res := &pb.BoundaryResponse{}
	if c != nil {
		res.LatestMsgId = c.latest
	}
	return res, err
}

func (s *Server) GetBotVisibleMessage(ctx context.Context, req *pb.BotEvent) (*pb.MessageResponse, error) {
	peer := int64(0)
	if req.GetGroupId() == "" {
		if req.GetBotUserId() != req.GetPeerId() {
			return nil, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "wrong private recipient")
		}
		peer = req.GetSenderId()
	}
	t, err := s.botTarget(ctx, req.GetBotUserId(), peer, req.GetGroupId())
	if err != nil {
		return nil, err
	}
	if peer != 0 {
		if err = s.sendAllowed(ctx, t); err != nil {
			return nil, err
		}
	}
	res := &pb.MessageResponse{}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		c, err := t.find(ctx, tx)
		if err != nil || c == nil {
			return err
		}
		row, err := db.First[model.Meta](ctx, tx, eq("record_key", key(c.id, req.MsgId)))
		if err != nil || row == nil {
			return err
		}
		if row.InstallationId != "" || row.SenderId != req.SenderId || row.Kind == int64(pb.Kind_KIND_ENCRYPTED) || row.Kind == int64(pb.Kind_KIND_CONTACT_CARD) {
			return nil
		}
		res.Message, err = getEntry(ctx, tx, t.owner, "", row)
		return err
	})
	return res, err
}
