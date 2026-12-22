package bot

import (
	"context"
	"fmt"
	"strconv"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
)

// A destination is always resolved by the platform. The merchant never picks
// an IM sender, recipient, group, internal message number or block position.
type destination struct {
	bot      *model.Bot
	merchant *model.Merchant
	install  *model.Installation
}

func (s *Server) destination(ctx context.Context, id string) (destination, error) {
	i, err := db.First[model.Installation](ctx, s.db, eq("id", id))
	if err != nil {
		return destination{}, err
	}
	if i == nil || !i.Active {
		return destination{}, unavailable()
	}
	b, m, err := liveBot(ctx, s.db, i.BotId)
	return destination{b, m, i}, err
}

func (d destination) matches(bot, merchant, permission int64) bool {
	return d.bot.Epoch == bot && d.merchant.Epoch == merchant && d.install.Epoch == permission
}

func (d destination) ref(id int64) *msg.StreamRef {
	i := d.install
	return &msg.StreamRef{BotUserId: d.bot.UserId, PeerId: i.TargetId, GroupId: i.GroupId, MsgId: id, InstallationId: i.Id}
}

func (s *Server) messageID(d destination, id int64) string {
	scope := d.install.ConversationId
	if d.install.GroupId == "" {
		scope += "/" + d.bot.Id
	}
	return s.scoped("om_", d.merchant.Id, fmt.Sprintf("%s/%d", scope, id))
}

func (s *Server) post(ctx context.Context, d destination, key string, k msg.Kind, content *msg.MessageContent, multi bool, actor int64) (*msg.Entry, error) {
	i := d.install
	content, err := s.resolveContent(ctx, d.bot, content)
	if err != nil {
		return nil, err
	}
	r, err := s.messages.SendAsBot(ctx, &msg.BotSendRequest{
		BotUserId:      d.bot.UserId,
		PeerId:         i.TargetId,
		GroupId:        i.GroupId,
		ClientMsgId:    digest(i.Id + "/" + key),
		Kind:           k,
		Content:        content,
		MultiBlock:     multi,
		InstallationId: i.Id,
		InitiatorId:    actor,
	})
	return r.GetMessage(), err
}

func (s *Server) appendBlock(ctx context.Context, d destination, id, last int64, key string, k msg.Kind, c *msg.MessageContent) (int64, error) {
	c, err := s.streamContent(ctx, d.bot, c)
	if err != nil {
		return 0, err
	}
	r, err := s.messages.AppendBlock(ctx, &msg.AppendBlockRequest{Stream: d.ref(id), ExpectedLastBlockId: last, ClientBlockId: digest(key), Kind: k, Content: c})
	return r.GetBlockId(), err
}

func (s *Server) finish(ctx context.Context, d destination, id int64, normal bool) error {
	_, err := s.messages.FinishStream(ctx, &msg.FinishStreamRequest{Stream: d.ref(id), Normal: normal})
	return err
}

func (s *Server) SendMessage(ctx context.Context, r *pb.SendRequest) (*pb.SentResponse, error) {
	return s.activeSend(ctx, r, false)
}

func (s *Server) StartStream(ctx context.Context, r *pb.SendRequest) (*pb.SentResponse, error) {
	return s.activeSend(ctx, r, true)
}

func (s *Server) activeSend(ctx context.Context, r *pb.SendRequest, stream bool) (*pb.SentResponse, error) {
	if r.ClientMsgId == "" || len(r.ClientMsgId) > 128 {
		return nil, invalid("client_msg_id required")
	}
	var d destination
	var a *streamAccess
	var err error
	key := "active/" + r.ClientMsgId
	var actor int64
	if r.ReplyToken != "" {
		if r.ConversationId != "" {
			return nil, invalid("choose reply_token or conversation_id")
		}
		hash, bot, err := programIdentity(ctx, r.SessionToken)
		if err != nil {
			return nil, err
		}
		a, err = s.accessStream(r.ReplyToken, "", hash, bot)
		if err != nil {
			return nil, err
		}
		if err = s.acquire(ctx, a); err != nil {
			return nil, err
		}
		d = routeDestination(a.route)
		actor = a.route.ActorId
		key = "reply/" + a.route.EventId + "/" + r.ClientMsgId
	} else {
		b, m, err := s.program(ctx, r.SessionToken)
		if err != nil {
			return nil, err
		}
		i, err := db.First[model.Installation](ctx, s.db, eq("bot_id", b.Id), eq("conversation_id", r.ConversationId))
		if err != nil {
			return nil, err
		}
		if i == nil || !i.Active || !b.CanSendMessage || !i.CanSendMessage {
			return nil, forbidden()
		}
		d = destination{b, m, i}
	}
	entry, err := s.post(ctx, d, key, r.Kind, r.Content, stream, actor)
	if err != nil {
		return nil, err
	}
	out := &pb.SentResponse{MessageId: s.messageID(d, entry.MsgId)}
	if !stream {
		return out, nil
	}
	out.StreamId = s.streamID(d.bot.UserId, d.install.TargetId, d.install.GroupId, entry.MsgId)
	if a == nil {
		a, err = s.accessStream("", out.StreamId, d.bot.TokenHash, d.bot.Id)
		if err != nil {
			return nil, err
		}
		start := entry.SentAtMs
		if start <= 0 {
			start = nowMS()
		}
		a.route = newRoute(d, 0, "", 0, start+replyTTL.Milliseconds())
		if err = s.installRoute(ctx, d, a.route, "", out.StreamId, "active"); err != nil {
			return nil, err
		}
	} else {
		a.id = out.StreamId
	}
	if err = s.attach(ctx, a, d, entry.MsgId); err != nil {
		// Rotation can race the initial Message RPC. Close only on a definite
		// denial. An uncertain Valkey result must remain idempotently retryable.
		if denied(err) {
			closeCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 3*time.Second)
			defer cancel()
			_ = s.finish(closeCtx, d, entry.MsgId, false)
		}
		return nil, err
	}
	return out, nil
}

func (s *Server) AppendStream(ctx context.Context, r *pb.AppendRequest) (*pb.SentResponse, error) {
	if r.ClientBlockId == "" || len(r.ClientBlockId) > 128 {
		return nil, invalid("client_block_id required")
	}
	a, err := s.writer(ctx, r.SessionToken, r.ReplyToken, r.StreamId)
	if err != nil {
		return nil, err
	}
	if a.ended {
		return nil, conflict()
	}
	d := routeDestination(a.route)
	call, cancel := context.WithTimeout(ctx, streamRPCBudget)
	defer cancel()
	n, err := s.appendBlock(call, d, a.msgID, a.last, r.ClientBlockId, r.Kind, r.Content)
	if err != nil {
		_ = s.releaseWriter(ctx, a, "")
		return nil, err
	}
	if err = s.releaseWriter(ctx, a, strconv.FormatInt(n, 10)); err != nil {
		return nil, err
	}
	return &pb.SentResponse{MessageId: s.messageID(d, a.msgID), StreamId: a.id}, nil
}

func (s *Server) FinishStream(ctx context.Context, r *pb.FinishRequest) (*pb.SentResponse, error) {
	a, err := s.writer(ctx, r.SessionToken, r.ReplyToken, r.StreamId)
	if err != nil {
		return nil, err
	}
	d := routeDestination(a.route)
	if !a.ended {
		call, cancel := context.WithTimeout(ctx, streamRPCBudget)
		defer cancel()
		if err = s.finish(call, d, a.msgID, true); err != nil {
			_ = s.releaseWriter(ctx, a, "")
			return nil, err
		}
		if err = s.releaseWriter(ctx, a, "end"); err != nil {
			return nil, err
		}
	}
	return &pb.SentResponse{MessageId: s.messageID(d, a.msgID), StreamId: a.id}, nil
}
