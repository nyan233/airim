package message

import (
	"context"
	"log/slog"
	"os"
	"time"

	db "github.com/nyan233/airim/infra/database"
	botpb "github.com/nyan233/airim/service/bot/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

// Revocation does not require current send permission. Resolve the peer
// before opening the write transaction and keep the event on lookup failure.
func (s *Server) revokeMayReachBot(ctx context.Context, t conversationTarget) bool {
	if os.Getenv("AIRIM_BOT_EVENTS") == "off" {
		return false
	}
	if t.group != "" {
		return true
	}
	lookup, cancel := context.WithTimeout(ctx, 250*time.Millisecond)
	defer cancel()
	res, err := s.users.GetProfile(lookup, &userpb.GetProfileRequest{UserId: t.peer})
	return err != nil || res.GetProfile().GetId() != t.peer || res.GetProfile().GetIsBot()
}

type botPublisher interface {
	PublishMessage(context.Context, *botpb.PublishMessageRequest) (*botpb.PublishMessageResponse, error)
}

func botReference(t conversationTarget, row *model.Meta) *pb.BotEvent {
	return &pb.BotEvent{SenderId: t.owner, PeerId: t.peer,
		GroupId: t.group, MsgId: row.MsgId, SentAtMs: row.SentAtMs}
}

// The IM write has committed. A failed handoff cannot roll it back, and a
// client retry must not trigger the same event again.
func (s *Server) publishBot(ctx context.Context, kind botpb.PublishMessageRequest_Kind, event *pb.BotEvent, content *pb.MessageContent) {
	if event == nil || os.Getenv("AIRIM_BOT_EVENTS") == "off" {
		return
	}
	req := &botpb.PublishMessageRequest{Kind: kind, Event: event}
	for _, node := range content.GetRichText().GetNodes() {
		if id := node.GetMentionUserId(); id > 0 {
			req.MentionedUserIds = append(req.MentionedUserIds, id)
		}
	}
	call, cancel := context.WithTimeout(context.WithoutCancel(ctx), 2*time.Second)
	defer cancel()
	if _, err := s.bots.PublishMessage(call, req); err != nil {
		slog.WarnContext(ctx, "bot handoff failed after message commit", "kind", kind,
			"sender_id", event.SenderId, "peer_id", event.PeerId, "group_id", event.GroupId, "msg_id", event.MsgId, "error", err)
	}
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
		if _, err = s.checkSendAccess(ctx, t); err != nil {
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
