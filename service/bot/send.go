package bot

import (
	"context"
	"fmt"
	db "github.com/nyan233/airim/infra/service/database/client"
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

func (s *Server) current(ctx context.Context, d destination) error {
	next, err := s.destination(ctx, d.install.Id)
	if err != nil {
		return err
	}
	if !next.matches(d.bot.Epoch, d.merchant.Epoch, d.install.Epoch) {
		return unavailable()
	}
	return nil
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
	if err := s.current(ctx, d); err != nil {
		return nil, err
	}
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
	if err := s.current(ctx, d); err != nil {
		return 0, err
	}
	c, err := s.resolveContent(ctx, d.bot, c)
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
	b, m, err := s.program(ctx, r.SessionToken)
	if err != nil {
		return nil, err
	}
	if r.ClientMsgId == "" || len(r.ClientMsgId) > 128 {
		return nil, invalid("client_msg_id required")
	}
	i, err := db.First[model.Installation](ctx, s.db, eq("bot_id", b.Id), eq("conversation_id", r.ConversationId))
	if err != nil {
		return nil, err
	}
	if i == nil || !i.Active || !b.CanSendMessage || !i.CanSendMessage {
		return nil, forbidden()
	}
	d := destination{b, m, i}
	entry, err := s.post(ctx, d, "active/"+r.ClientMsgId, r.Kind, r.Content, stream, 0)
	if err != nil {
		return nil, err
	}
	res := &pb.SentResponse{MessageId: s.messageID(d, entry.MsgId)}
	if !stream {
		return res, nil
	}
	res.StreamId = s.scoped("st_", b.MerchantId, i.Id+"/"+res.MessageId)
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		old, err := db.First[model.Stream](ctx, tx, eq("id", res.StreamId))
		if err != nil || old != nil {
			return err
		}
		_, err = tx.Insert(ctx, &model.Stream{
			Id:              res.StreamId,
			BotId:           b.Id,
			InstallationId:  i.Id,
			MsgId:           entry.MsgId,
			PermissionEpoch: i.Epoch,
			BotEpoch:        b.Epoch,
			MerchantEpoch:   m.Epoch,
		})
		return err
	})
	return res, err
}

func (s *Server) stream(ctx context.Context, session, id string) (destination, *model.Stream, error) {
	b, _, err := s.program(ctx, session)
	if err != nil {
		return destination{}, nil, err
	}
	st, err := db.First[model.Stream](ctx, s.db, eq("id", id), eq("bot_id", b.Id))
	if err != nil {
		return destination{}, nil, err
	}
	if st == nil {
		return destination{}, nil, notFound()
	}
	d, err := s.destination(ctx, st.InstallationId)
	if err != nil {
		return destination{}, nil, err
	}
	if !d.matches(st.BotEpoch, st.MerchantEpoch, st.PermissionEpoch) || !d.install.CanSendMessage || b.Epoch != st.BotEpoch {
		return destination{}, nil, forbidden()
	}
	return d, st, nil
}

func (s *Server) AppendStream(ctx context.Context, r *pb.AppendRequest) (*pb.SentResponse, error) {
	d, st, err := s.stream(ctx, r.SessionToken, r.StreamId)
	if err != nil {
		return nil, err
	}
	if st.Ended {
		return nil, conflict()
	}
	if r.ClientBlockId == "" || len(r.ClientBlockId) > 128 {
		return nil, invalid("client_block_id required")
	}
	n, err := s.appendBlock(ctx, d, st.MsgId, st.LastBlockId, r.ClientBlockId, r.Kind, r.Content)
	if err != nil {
		return nil, err
	}
	if n > st.LastBlockId {
		_, err = s.db.Update(ctx, st, db.Set{"last_block_id": n}, eq("id", st.Id), db.Where{Column: "last_block_id", Comparison: db.Less, Value: n})
	}
	return &pb.SentResponse{MessageId: s.messageID(d, st.MsgId), StreamId: st.Id}, err
}

func (s *Server) FinishStream(ctx context.Context, r *pb.FinishRequest) (*pb.SentResponse, error) {
	d, st, err := s.stream(ctx, r.SessionToken, r.StreamId)
	if err != nil {
		return nil, err
	}
	if !st.Ended {
		if err = s.finish(ctx, d, st.MsgId, true); err != nil {
			return nil, err
		}
		_, err = s.db.Update(ctx, st, db.Set{"ended": true}, eq("id", st.Id))
	}
	return &pb.SentResponse{MessageId: s.messageID(d, st.MsgId), StreamId: st.Id}, err
}
