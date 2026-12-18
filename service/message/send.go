package message

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"time"

	db "github.com/nyan233/airim/infra/database"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

const revokeWindow = 5 * time.Minute

func (s *Server) sendAllowed(ctx context.Context, t conversationTarget) error {
	if t.group != "" {
		if !t.canSend {
			return reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "group speaking permission required")
		}
		return nil
	}
	allowed, err := s.contacts.CheckRelationship(ctx, &contactpb.RelationshipRequest{UserId: t.owner, PeerId: t.peer})
	if err != nil {
		return err
	}
	if !allowed.Accepted {
		return reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "only contacts may exchange new messages")
	}
	policy, err := s.users.GetChatPolicy(ctx, &userpb.ChatPolicyRequest{UserId: t.owner, PeerId: t.peer})
	if err != nil {
		return err
	}
	if policy.Blocked {
		return reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "sending to this user is not allowed")
	}
	return nil
}

func priorSend(ctx context.Context, tx *db.Tx, conversation *stream, t conversationTarget, clientID, fingerprint string) (*pb.Entry, error) {
	if conversation == nil {
		return nil, nil
	}
	row, err := db.First[model.Meta](ctx, tx, eq("conversation_id", conversation.id), eq("sender_id", t.owner), eq("client_msg_id", clientID))
	if row == nil || err != nil {
		return nil, err
	}
	if row.Fingerprint != fingerprint {
		return nil, reject(pb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT, "client_msg_id was used for different content")
	}
	return getEntry(ctx, tx, t.owner, t.device, row)
}

func cardContent(card *pb.ContactCardContent) *pb.MessageContent {
	return &pb.MessageContent{Body: &pb.MessageContent_ContactCard{ContactCard: card}}
}

func (s *Server) Send(ctx context.Context, req *pb.SendRequest) (*pb.MessageResponse, error) {
	t, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	return s.send(ctx, t, req, nil)
}

func (s *Server) send(ctx context.Context, t conversationTarget, req *pb.SendRequest, bot *pb.BotSendRequest) (*pb.MessageResponse, error) {
	multi := bot.GetMultiBlock()
	data, err := encodeContent(req, multi)
	if err != nil {
		return nil, err
	}
	return s.storeMessage(ctx, t, req, bot, data)
}

func (s *Server) storeMessage(ctx context.Context, t conversationTarget, req *pb.SendRequest, bot *pb.BotSendRequest, data []byte) (*pb.MessageResponse, error) {
	multi := bot.GetMultiBlock()
	digest := sha256.Sum256(append([]byte{byte(req.Kind)}, data...))
	fingerprint := hex.EncodeToString(digest[:])
	if bot != nil {
		fingerprint = fmt.Sprintf("bot:%s:%t:%d:%s", bot.InstallationId, multi, bot.InitiatorId, fingerprint)
	}
	response := &pb.MessageResponse{}
	findPrior := func(tx *db.Tx) (*stream, error) {
		c, err := t.find(ctx, tx)
		if err != nil {
			return nil, err
		}
		response.Message, err = priorSend(ctx, tx, c, t, req.ClientMsgId, fingerprint)
		return c, err
	}
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		_, err := findPrior(tx)
		return err
	})
	if err != nil || response.Message != nil {
		return response, err
	}
	if req.Kind != pb.Kind_KIND_CALL {
		if err := s.sendAllowed(ctx, t); err != nil {
			return nil, err
		}
	}
	if err := s.validateDeliveryContent(ctx, t, req); err != nil {
		return nil, err
	}
	content := req.Content
	if card := content.GetContactCard(); card != nil {
		if card.ContactId == t.owner {
			return nil, invalidContent("cannot recommend yourself")
		}
		if err := s.sendAllowed(ctx, conversationTarget{owner: t.owner, peer: card.ContactId}); err != nil {
			return nil, err
		}
		res, err := s.users.GetProfile(ctx, &userpb.GetProfileRequest{UserId: card.ContactId})
		if err != nil {
			return nil, err
		}
		p := res.GetProfile()
		content = cardContent(&pb.ContactCardContent{ContactId: card.ContactId, UserName: p.GetName(), UserAvatar: p.GetAvatarUrl(), UserSign: p.GetSignature()})
		data, err = proto.Marshal(content)
		if err != nil {
			return nil, err
		}
	}
	err = s.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
		c, err := findPrior(tx)
		if err != nil || response.Message != nil {
			return err
		}
		if c == nil {
			c, err = t.create(ctx, tx)
			if err != nil {
				return err
			}
		}
		if err := c.advance(ctx, tx); err != nil {
			return err
		}
		row := &model.Meta{Key: key(c.id, c.latest), ConversationId: c.id, MsgId: c.latest, SenderId: t.owner, ClientMsgId: req.ClientMsgId,
			Kind: int64(req.Kind), Fingerprint: fingerprint, SentAtMs: time.Now().UnixMilli()}
		if bot != nil {
			row.InstallationId = bot.InstallationId
			row.InitiatorId = bot.InitiatorId
		}
		if multi {
			row.Kind = int64(pb.Kind_KIND_MULTI_BLOCK)
			row.TotalBytes = int64(len(data))
		}
		if _, err := tx.Insert(ctx, row); err != nil {
			return err
		}
		if multi {
			err = insertBlock(ctx, tx, hints, t, row, 0, "#first", fingerprint, req.Kind, data, content, false, row.SentAtMs)
		} else {
			_, err = tx.Insert(ctx, &model.Payload{Key: row.Key, Data: data})
		}
		if err != nil {
			return err
		}
		if bot == nil && req.Kind != pb.Kind_KIND_ENCRYPTED && req.Kind != pb.Kind_KIND_CONTACT_CARD && req.Kind != pb.Kind_KIND_CALL {
			if err = enqueueBotEvent(ctx, tx, t, row, "message.new"); err != nil {
				return err
			}
		}
		if err := t.notifyMessage(ctx, tx, hints, c, row.MsgId, "message.new", row.SentAtMs); err != nil {
			return err
		}
		response.Message = &pb.Entry{MsgId: row.MsgId, SenderId: t.owner, ClientMsgId: req.ClientMsgId, Kind: req.Kind,
			Content: contentForDevice(content, t.device), SentAtMs: row.SentAtMs}
		if multi {
			response.Message.Kind = pb.Kind_KIND_MULTI_BLOCK
			response.Message.Content = nil
		}
		return nil
	})
	return response, err
}

func (s *Server) Revoke(ctx context.Context, req *pb.MessageRequest) (*pb.MessageResponse, error) {
	t, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	if req.GetMsgId() <= 0 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid msg_id")
	}
	result := &pb.MessageResponse{}
	err = s.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
		c, err := t.find(ctx, tx)
		if err != nil {
			return err
		}
		if c == nil {
			return reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "conversation not found")
		}
		row, err := db.First[model.Meta](ctx, tx, eq("record_key", key(c.id, req.MsgId)))
		if err != nil {
			return err
		}
		if row == nil {
			return reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "message not found")
		}
		if row.SenderId != t.owner {
			return reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "only the sender may revoke this message")
		}
		if row.RevokedAtMs == 0 {
			now := time.Now().UnixMilli()
			if now-row.SentAtMs >= revokeWindow.Milliseconds() {
				return reject(pb.ErrorCode_MESSAGE_REVOKE_EXPIRED, "the five minute recall window has ended")
			}
			row.RevokedAtMs = now
			if _, err := tx.Update(ctx, row, db.Set{"revoked_at_ms": now}, eq("record_key", row.Key)); err != nil {
				return err
			}
			if row.InstallationId == "" && pb.Kind(row.Kind) != pb.Kind_KIND_ENCRYPTED && pb.Kind(row.Kind) != pb.Kind_KIND_CONTACT_CARD && pb.Kind(row.Kind) != pb.Kind_KIND_CALL {
				if err = enqueueBotEvent(ctx, tx, t, row, "message.revoked"); err != nil {
					return err
				}
			}
			if _, err := tx.Delete(ctx, &model.Payload{}, eq("record_key", row.Key)); err != nil {
				return err
			}
			if err := t.notifyMessage(ctx, tx, hints, c, row.MsgId, "message.revoked", now); err != nil {
				return err
			}
		}
		result.Message, err = getEntry(ctx, tx, t.owner, t.device, row)
		return err
	})
	return result, err
}
