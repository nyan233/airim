package message

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"regexp"
	"strings"
	"time"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/service/database/client"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	jjs "github.com/nyan233/jjs-go"
)

var clientIDPattern = regexp.MustCompile("^[A-Za-z0-9_.-]{1,100}$")

const revokeWindow = 5 * time.Minute

type richNode struct {
	Type   string `json:"type"`
	Text   string `json:"text"`
	UserID int64  `json:"user_id"`
}

func validateContent(req *pb.SendRequest, sender int64) error {
	content := req.GetContent()
	if !clientIDPattern.MatchString(req.GetClientMsgId()) || len(content) > 8192 || strings.TrimSpace(content) == "" || !utf8.ValidString(content) {
		return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid client_msg_id or content")
	}
	switch req.GetKind() {
	case pb.Kind_KIND_TEXT:
		return nil
	case pb.Kind_KIND_RICH_TEXT:
		var nodes []richNode
		if err := jjs.Unmarshal([]byte(content), &nodes); err != nil || len(nodes) == 0 || len(nodes) > 128 {
			return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid rich text nodes")
		}
		for _, node := range nodes {
			switch node.Type {
			case "text":
				if node.Text == "" || node.UserID != 0 {
					return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid text node")
				}
			case "mention":
				if node.Text == "" || (node.UserID != sender && node.UserID != req.PeerId) {
					return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "mention must refer to a conversation participant")
				}
			default:
				return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "unknown rich text node")
			}
		}
		return nil
	default:
		return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "unsupported message kind")
	}
}

func (s *Server) sendAllowed(ctx context.Context, sender, peer int64) error {
	allowed, err := s.contacts.CheckRelationship(ctx, &contactpb.RelationshipRequest{UserId: sender, PeerId: peer})
	if err != nil {
		return err
	}
	if !allowed.Accepted {
		return reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "only contacts may exchange new messages")
	}
	policy, err := s.users.GetChatPolicy(ctx, &userpb.ChatPolicyRequest{UserId: sender, PeerId: peer})
	if err != nil {
		return err
	}
	if policy.Blocked {
		return reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "sending to this user is not allowed")
	}
	return nil
}

func priorSend(ctx context.Context, tx *db.Tx, conversation *model.Conversation, sender int64, clientID, fingerprint string) (*pb.Entry, error) {
	if conversation == nil {
		return nil, nil
	}
	row, err := db.First[model.Meta](ctx, tx, eq("conversation_id", conversation.Id), eq("sender_id", sender), eq("client_msg_id", clientID))
	if row == nil || err != nil {
		return nil, err
	}
	if row.Fingerprint != fingerprint {
		return nil, reject(pb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT, "client_msg_id was used for different content")
	}
	return getEntry(ctx, tx, sender, row)
}

func (s *Server) Send(ctx context.Context, req *pb.SendRequest) (*pb.MessageResponse, error) {
	peer := req.GetPeerId()
	identity, err := s.identity(ctx, req.GetSessionToken(), peer)
	if err != nil {
		return nil, err
	}
	sender := identity.UserId
	if err := validateContent(req, sender); err != nil {
		return nil, err
	}
	digest := sha256.Sum256(append([]byte{byte(req.Kind)}, req.Content...))
	fingerprint := hex.EncodeToString(digest[:])
	response := &pb.MessageResponse{}
	findPrior := func(tx *db.Tx) (*model.Conversation, error) {
		c, err := findConversation(ctx, tx, sender, peer)
		if err != nil {
			return nil, err
		}
		response.Message, err = priorSend(ctx, tx, c, sender, req.ClientMsgId, fingerprint)
		return c, err
	}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		_, err := findPrior(tx)
		return err
	})
	if err != nil || response.Message != nil {
		return response, err
	}
	if err := s.sendAllowed(ctx, sender, peer); err != nil {
		return nil, err
	}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		c, err := findPrior(tx)
		if err != nil || response.Message != nil {
			return err
		}
		if c == nil {
			c = &model.Conversation{LowId: min(sender, peer), HighId: max(sender, peer)}
			inserted, err := tx.Insert(ctx, c, "low_id", "high_id", "latest_msg_id")
			if err != nil {
				return err
			}
			c.Id = inserted.LastInsertID
		}
		c.LatestMsgId++
		row := &model.Meta{
			Key: key(c.Id, c.LatestMsgId), ConversationId: c.Id, MsgId: c.LatestMsgId,
			SenderId: sender, ClientMsgId: req.ClientMsgId, Kind: int64(req.Kind),
			Fingerprint: fingerprint, SentAtMs: time.Now().UnixMilli(),
		}
		if _, err := tx.Update(ctx, c, db.Set{"latest_msg_id": c.LatestMsgId}, eq("id", c.Id)); err != nil {
			return err
		}
		if _, err := tx.Insert(ctx, row); err != nil {
			return err
		}
		if _, err := tx.Insert(ctx, &model.Body{Key: row.Key, Content: req.Content}); err != nil {
			return err
		}
		if err := enqueueBoth(ctx, tx, c, row.MsgId, "message.new", row.SentAtMs); err != nil {
			return err
		}
		response.Message = &pb.Entry{MsgId: row.MsgId, SenderId: sender, ClientMsgId: req.ClientMsgId, Kind: req.Kind, Content: req.Content, SentAtMs: row.SentAtMs}
		return nil
	})
	return response, err
}

func (s *Server) Revoke(ctx context.Context, req *pb.MessageRequest) (*pb.MessageResponse, error) {
	identity, err := s.identity(ctx, req.GetSessionToken(), req.GetPeerId())
	if err != nil {
		return nil, err
	}
	if req.GetMsgId() <= 0 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid msg_id")
	}
	result := &pb.MessageResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		c, err := findConversation(ctx, tx, identity.UserId, req.PeerId)
		if err != nil {
			return err
		}
		if c == nil {
			return reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "conversation not found")
		}
		row, err := db.First[model.Meta](ctx, tx, eq("record_key", key(c.Id, req.MsgId)))
		if err != nil {
			return err
		}
		if row == nil {
			return reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "message not found")
		}
		if row.SenderId != identity.UserId {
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
			if _, err := tx.Delete(ctx, &model.Body{}, eq("record_key", row.Key)); err != nil {
				return err
			}
			if err := enqueueBoth(ctx, tx, c, row.MsgId, "message.revoked", now); err != nil {
				return err
			}
		}
		result.Message, err = getEntry(ctx, tx, identity.UserId, row)
		return err
	})
	return result, err
}
