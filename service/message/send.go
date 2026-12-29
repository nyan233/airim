package message

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"time"

	db "github.com/nyan233/airim/infra/database"
	botpb "github.com/nyan233/airim/service/bot/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

const revokeWindow = 5 * time.Minute

// checkSendAccess returns the peer policy for private sends. Group access
// was resolved by target and has no individual recipient policy.
func (s *Server) checkSendAccess(ctx context.Context, t conversationTarget) (*userpb.ChatPolicyResponse, error) {
	if t.group != "" {
		if !t.canSend {
			return nil, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "group speaking permission required")
		}
		return nil, nil
	}
	allowed, err := s.contacts.CheckRelationship(ctx, &contactpb.RelationshipRequest{UserId: t.owner, PeerId: t.peer})
	if err != nil {
		return nil, err
	}
	if !allowed.Accepted {
		return nil, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "only contacts may exchange new messages")
	}
	policy, err := s.users.GetChatPolicy(ctx, &userpb.ChatPolicyRequest{UserId: t.owner, PeerId: t.peer})
	if err != nil {
		return nil, err
	}
	if policy.Blocked {
		return nil, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "sending to this user is not allowed")
	}
	return policy, nil
}

func retryKey(conversationID, sender int64, clientID string) []db.Where {
	return []db.Where{eq("conversation_id", conversationID), eq("sender_id", sender), eq("client_msg_id", clientID)}
}

func priorSend(ctx context.Context, tx *db.Tx, conversation *stream, t conversationTarget, clientID, fingerprint string) (*pb.Entry, error) {
	if conversation == nil {
		return nil, nil
	}
	row, err := db.First[model.Meta](ctx, tx, retryKey(conversation.id, t.owner, clientID)...)
	if row == nil || err != nil {
		return nil, err
	}
	if row.MsgId < t.firstVisible {
		return nil, reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "message not found")
	}
	if row.Fingerprint != fingerprint {
		return nil, reject(pb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT, "client_msg_id was used for different content")
	}
	return getEntry(ctx, tx, t.owner, t.device, row)
}

// A new client ID needs only an index lookup. A replay must read metadata
// and content together, even if the sender has since lost permission.
func (s *Server) checkPrivateRetry(ctx context.Context, t conversationTarget, clientID, fingerprint string) (*stream, *pb.Entry, error) {
	c, err := t.find(ctx, s.db)
	if err != nil || c == nil {
		return nil, nil, err
	}
	var matches []model.Meta
	err = s.db.Select(ctx, &matches, db.Query{
		Columns: []string{"conversation_id"}, Where: retryKey(c.id, t.owner, clientID),
	})
	if err != nil || len(matches) == 0 {
		return c, nil, err
	}
	var entry *pb.Entry
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		var readErr error
		entry, readErr = priorSend(ctx, tx, c, t, clientID, fingerprint)
		return readErr
	})
	return nil, entry, err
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
	if req.GetContent().GetRichText() != nil {
		req = proto.Clone(req).(*pb.SendRequest)
		req.Content.GetRichText().MentionRevision = 0
	}
	data, err := encodeContent(req, multi)
	if err != nil {
		return nil, err
	}
	return s.storeMessage(ctx, t, req, bot, data)
}

func (s *Server) storeMessage(ctx context.Context, t conversationTarget, req *pb.SendRequest, bot *pb.BotSendRequest, data []byte) (*pb.MessageResponse, error) {
	multi := bot.GetMultiBlock()
	var err error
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
	var checked *stream
	if t.group == "" {
		checked, response.Message, err = s.checkPrivateRetry(ctx, t, req.ClientMsgId, fingerprint)
	} else {
		err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
			_, err := findPrior(tx)
			return err
		})
	}
	if err != nil || response.Message != nil {
		return response, err
	}
	var policy *userpb.ChatPolicyResponse
	if req.Kind != pb.Kind_KIND_CALL {
		policy, err = s.checkSendAccess(ctx, t)
		if err != nil {
			return nil, err
		}
		if policy.GetRequireE2Ee() && req.Kind != pb.Kind_KIND_ENCRYPTED {
			return nil, reject(pb.ErrorCode_MESSAGE_E2EE_REQUIRED, "end-to-end encryption required for this conversation")
		}
	}
	// Keep group events and handle old User replicas that omit peer_is_bot.
	notifyBot := (policy == nil || policy.PeerIsBot == nil || policy.GetPeerIsBot()) &&
		bot == nil && req.Kind != pb.Kind_KIND_ENCRYPTED && req.Kind != pb.Kind_KIND_CONTACT_CARD && req.Kind != pb.Kind_KIND_CALL
	if err := s.validateDeliveryContent(ctx, t, req); err != nil {
		return nil, err
	}
	content := req.Content
	// Preserve the original retry fingerprint, but store the server's
	// canonical labels and membership snapshot in the shared payload.
	if proto.Size(content) > 12<<10 {
		return nil, invalidContent("message too large")
	}
	if req.Kind == pb.Kind_KIND_FILE || req.Kind == pb.Kind_KIND_RICH_TEXT {
		data, err = proto.Marshal(content)
		if err != nil {
			return nil, err
		}
	}
	senderName := s.pushSenderName(ctx, t.owner, req.Kind)
	if card := content.GetContactCard(); card != nil {
		if card.ContactId == t.owner {
			return nil, invalidContent("cannot recommend yourself")
		}
		if _, err := s.checkSendAccess(ctx, conversationTarget{owner: t.owner, peer: card.ContactId}); err != nil {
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
	var event *pb.BotEvent
	err = s.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
		event = nil
		c, err := advanceCheckedPrivate(ctx, tx, checked)
		if err != nil {
			return err
		}
		if c == nil {
			c, err = findPrior(tx)
			if err != nil || response.Message != nil {
				return err
			}
			c, err = t.nextMessage(ctx, tx, c)
			if err != nil {
				return err
			}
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
		payload := &model.Payload{Key: row.Key, Data: data}
		if t.group == "" && !multi {
			err = tx.InsertBatch(ctx, row, payload)
		} else {
			if _, err := tx.Insert(ctx, row); err != nil {
				return err
			}
			if multi {
				err = insertBlock(ctx, tx, hints, t, row, 0, "#first", fingerprint, req.Kind, data, content, false, row.SentAtMs)
			} else {
				_, err = tx.Insert(ctx, payload)
			}
		}
		if err != nil {
			return err
		}
		if notifyBot {
			event = botReference(t, row)
		}
		entry := &pb.Entry{MsgId: row.MsgId, SenderId: t.owner, ClientMsgId: req.ClientMsgId,
			Kind: pb.Kind(row.Kind), Content: content, SentAtMs: row.SentAtMs}
		if multi {
			entry.Content = nil
		}
		hint := t.notifyMessage(hints, c, row.MsgId, "message.new")
		hint.entry = entry
		hint.senderName, hint.groupName = senderName, t.groupName
		response.Message = entryForDevice(entry, t.owner, t.device)
		return nil
	})
	if err == nil && event != nil {
		s.publishBot(ctx, botpb.PublishMessageRequest_NEW, event, content)
	}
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
	if req.MsgId < t.firstVisible {
		return nil, reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "message not found")
	}
	notifyBot := s.revokeMayReachBot(ctx, t)
	var event *pb.BotEvent
	result := &pb.MessageResponse{}
	err = s.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
		event = nil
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
			if err := recordRevocation(ctx, tx, row); err != nil {
				return err
			}
			if notifyBot && row.InstallationId == "" && pb.Kind(row.Kind) != pb.Kind_KIND_ENCRYPTED && pb.Kind(row.Kind) != pb.Kind_KIND_CONTACT_CARD && pb.Kind(row.Kind) != pb.Kind_KIND_CALL {
				event = botReference(t, row)
			}
			if _, err := tx.Delete(ctx, &model.Payload{}, eq("record_key", row.Key)); err != nil {
				return err
			}
			t.notifyMessage(hints, c, row.MsgId, "message.revoked")
		}
		result.Message, err = getEntry(ctx, tx, t.owner, t.device, row)
		return err
	})
	if err == nil && event != nil {
		s.publishBot(ctx, botpb.PublishMessageRequest_REVOKED, event, nil)
	}
	return result, err
}
