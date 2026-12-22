package message

import (
	"context"
	"crypto/sha256"
	"fmt"
	"log/slog"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	botpb "github.com/nyan233/airim/service/bot/client/pb"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

const blockWritten = "message.block.written"
const streamTTL = 24 * time.Hour

func botOnly(ctx context.Context) error {
	if rpc.HeadersFromContext(ctx).FromService != "bot" {
		return reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "bot service required")
	}
	return nil
}

// Bot accounts have no device sessions. Only the direct bot RPC caller may
// provide a sender and it must resolve to an actual platform bot.
func (s *Server) botTarget(ctx context.Context, owner, peer int64, group string) (conversationTarget, error) {
	t := conversationTarget{owner: owner, peer: peer, group: group}
	if err := botOnly(ctx); err != nil {
		return t, err
	}
	if owner <= 0 || peer < 0 || owner == peer || (peer == 0) == (group == "") {
		return t, invalidContent("invalid bot destination")
	}
	p, err := s.users.GetProfile(ctx, &userpb.GetProfileRequest{UserId: owner})
	if err != nil {
		return t, err
	}
	if !p.GetProfile().GetIsBot() {
		return t, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "sender is not a bot")
	}
	if group != "" {
		a, err := s.groups.CheckAccess(ctx, &grouppb.AccessRequest{GroupId: group, UserId: owner})
		if err != nil {
			return t, err
		}
		if !a.CanRead {
			return t, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "bot is not a member")
		}
		t.canSend = a.CanSend
	}
	return t, nil
}

func botContent(k pb.Kind) bool {
	switch k {
	case pb.Kind_KIND_TEXT, pb.Kind_KIND_IMAGE, pb.Kind_KIND_VIDEO, pb.Kind_KIND_AUDIO, pb.Kind_KIND_FILE, pb.Kind_KIND_LINK:
		return true
	}
	return false
}

func (s *Server) SendAsBot(ctx context.Context, req *pb.BotSendRequest) (*pb.MessageResponse, error) {
	t, err := s.botTarget(ctx, req.GetBotUserId(), req.GetPeerId(), req.GetGroupId())
	if err != nil {
		return nil, err
	}
	if req.InstallationId == "" || !botContent(req.Kind) {
		return nil, invalidContent("bot content or installation invalid")
	}
	return s.send(ctx, t, &pb.SendRequest{PeerId: t.peer, GroupId: t.group, Kind: req.Kind, Content: req.Content, ClientMsgId: req.ClientMsgId}, req)
}

func insertBlock(ctx context.Context, tx *db.Tx, hints *directHints, t conversationTarget, row *model.Meta, id int64, clientID, fp string, kind pb.Kind, body []byte, content *pb.MessageContent, end bool, now int64) error {
	block := &model.Block{
		RecordKey:      keyBlock(row.Key, id),
		ConversationId: row.ConversationId,
		MsgId:          row.MsgId,
		BlockId:        id,
		ClientBlockId:  clientID,
		Fingerprint:    fp,
		Kind:           int64(kind),
		Content:        body,
		ResourceId:     content.GetMedia().GetResourceId(),
		IsEnd:          end,
		CreatedAtMs:    now,
	}
	if _, err := tx.Insert(ctx, block); err != nil {
		return err
	}
	eventID := "block-" + block.RecordKey
	if t.group != "" {
		*hints = append(*hints, directHint{eventID: eventID, groupID: t.group, msgID: row.MsgId, blockID: id, kind: blockWritten})
		return nil
	}
	// The only terminal user of a private bot stream is the human participant.
	receiver := t.peer
	if t.owner != row.SenderId {
		receiver = t.owner
	}
	*hints = append(*hints, directHint{eventID: eventID, userID: receiver, peerID: row.SenderId, msgID: row.MsgId, blockID: id, kind: blockWritten})
	return nil
}

func keyBlock(key string, id int64) string { return fmt.Sprintf("%s:%d", key, id) }

func blockMeta(ctx context.Context, tx *db.Tx, t conversationTarget, id int64) (*model.Meta, error) {
	c, err := t.find(ctx, tx)
	if err != nil {
		return nil, err
	}
	if c != nil && id > 0 {
		row, err := db.First[model.Meta](ctx, tx, eq("record_key", key(c.id, id)))
		if err != nil {
			return nil, err
		}
		if row != nil && row.RevokedAtMs == 0 && row.Kind == int64(pb.Kind_KIND_MULTI_BLOCK) {
			return row, nil
		}
	}
	return nil, reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "multi-block message not found")
}

func streamClosed() error {
	return reject(pb.ErrorCode_MESSAGE_STREAM_CLOSED, "stream has ended or expired")
}

func checkWriter(row *model.Meta, ref *pb.StreamRef) error {
	if ref.GetInstallationId() == "" || row.InstallationId != ref.GetInstallationId() || row.SenderId != ref.GetBotUserId() {
		return reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "wrong stream owner")
	}
	return nil
}

func expired(sent, now int64) bool { return now >= sent+streamTTL.Milliseconds() }

func updateTail(ctx context.Context, tx *db.Tx, row *model.Meta, set db.Set) error {
	set["last_block_id"] = row.LastBlockId + 1
	result, err := tx.Update(ctx, row, set, eq("record_key", row.Key), eq("is_finished", false), eq("revoked_at_ms", int64(0)), eq("last_block_id", row.LastBlockId))
	if err == nil && result.RowsAffected != 1 {
		return db.ErrTransactionConflict
	}
	return err
}

func (s *Server) AppendBlock(ctx context.Context, req *pb.AppendBlockRequest) (*pb.BlockResponse, error) {
	ref := req.GetStream()
	t, err := s.botTarget(ctx, ref.GetBotUserId(), ref.GetPeerId(), ref.GetGroupId())
	if err != nil {
		return nil, err
	}
	if !botContent(req.Kind) {
		return nil, invalidContent("invalid block content")
	}
	input := &pb.SendRequest{PeerId: t.peer, GroupId: t.group, Kind: req.Kind, Content: req.Content, ClientMsgId: req.ClientBlockId}
	raw, err := encodeContent(input, true)
	if err != nil {
		return nil, err
	}
	if _, err = s.checkSendAccess(ctx, t); err != nil {
		return nil, err
	}
	if err = s.validateDeliveryContent(ctx, t, input); err != nil {
		return nil, err
	}
	fp := fmt.Sprintf("%x", sha256.Sum256(append([]byte{byte(req.Kind)}, raw...)))
	res := &pb.BlockResponse{}
	err = s.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
		row, err := blockMeta(ctx, tx, t, ref.MsgId)
		if err != nil {
			return err
		}
		if err = checkWriter(row, ref); err != nil {
			return err
		}
		prior, err := db.First[model.Block](ctx, tx, eq("conversation_id", row.ConversationId), eq("msg_id", ref.MsgId), eq("client_block_id", req.ClientBlockId))
		if err != nil {
			return err
		}
		if prior != nil {
			if prior.Fingerprint != fp {
				return reject(pb.ErrorCode_MESSAGE_IDEMPOTENCY_CONFLICT, "block key reused for different content")
			}
			res.BlockId = prior.BlockId
			return nil
		}
		now := time.Now().UnixMilli()
		if row.IsFinished || expired(row.SentAtMs, now) {
			return streamClosed()
		}
		if row.LastBlockId != req.ExpectedLastBlockId {
			return reject(pb.ErrorCode_MESSAGE_BLOCK_CONFLICT, "stream position changed")
		}
		size := row.TotalBytes + int64(len(raw))
		if size > 1<<20 || row.LastBlockId >= 16383 {
			return invalidContent("stream size limit reached")
		}
		if err = updateTail(ctx, tx, row, db.Set{"total_bytes": size}); err != nil {
			return err
		}
		res.BlockId = row.LastBlockId + 1
		return insertBlock(ctx, tx, hints, t, row, res.BlockId, req.ClientBlockId, fp, req.Kind, raw, req.Content, false, now)
	})
	return res, err
}

func (s *Server) FinishStream(ctx context.Context, req *pb.FinishStreamRequest) (*pb.BlockResponse, error) {
	ref := req.GetStream()
	t, err := s.botTarget(ctx, ref.GetBotUserId(), ref.GetPeerId(), ref.GetGroupId())
	if err != nil {
		return nil, err
	}
	return s.finish(ctx, t, ref.MsgId, ref, req.Normal, false)
}

func (s *Server) CancelStream(ctx context.Context, req *pb.MessageRequest) (*pb.BlockResponse, error) {
	t, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	return s.finish(ctx, t, req.MsgId, nil, false, false)
}

func (s *Server) finish(ctx context.Context, t conversationTarget, id int64, ref *pb.StreamRef, normal, automatic bool) (*pb.BlockResponse, error) {
	res := &pb.BlockResponse{}
	var event *pb.BotEvent
	err := s.writeWithHints(ctx, func(tx *db.Tx, hints *directHints) error {
		event = nil
		row, err := blockMeta(ctx, tx, t, id)
		if err != nil {
			return err
		}
		if ref != nil {
			if err = checkWriter(row, ref); err != nil {
				return err
			}
		} else if !automatic && t.owner != row.InitiatorId {
			return reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "only the initiator may stop this reply")
		}
		res.BlockId = row.LastBlockId
		if row.IsFinished {
			return nil
		}
		now := time.Now().UnixMilli()
		if expired(row.SentAtMs, now) != automatic {
			return streamClosed()
		}
		if err = updateTail(ctx, tx, row, db.Set{"is_finished": true, "finished_normally": normal}); err != nil {
			return err
		}
		if ref == nil && !automatic {
			event = botReference(t, row)
			event.BotUserId = row.SenderId
		}
		res.BlockId++
		return insertBlock(ctx, tx, hints, t, row, res.BlockId, "#end", "", 0, []byte{}, nil, true, now)
	})
	if err == nil && event != nil {
		s.publishBot(ctx, botpb.PublishMessageRequest_STREAM_CANCELLED, event, nil)
	}
	return res, err
}

func (s *Server) ListBlocks(ctx context.Context, req *pb.ListBlocksRequest) (*pb.BlocksResponse, error) {
	t, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	n, err := pageLimit(req.Limit)
	if err != nil {
		return nil, err
	}
	if req.GetAfterBlockId() < 0 {
		return nil, invalidContent("invalid block cursor")
	}
	res := &pb.BlocksResponse{}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		row, err := blockMeta(ctx, tx, t, req.MsgId)
		if err != nil {
			return err
		}
		res.LastBlockId = row.LastBlockId
		where := []db.Where{eq("conversation_id", row.ConversationId), eq("msg_id", row.MsgId)}
		if req.AfterBlockId != nil {
			where = append(where, rangeWhere("block_id", db.Greater, *req.AfterBlockId))
		}
		var blocks []model.Block
		if err = tx.Select(ctx, &blocks, db.Query{Where: where, Order: []db.Order{{Column: "block_id"}}, Limit: &n}); err != nil {
			return err
		}
		for _, b := range blocks {
			v := &pb.Block{MsgId: row.MsgId, BlockId: b.BlockId, Type: "end"}
			if !b.IsEnd {
				v.Type = "content"
				v.Kind = pb.Kind(b.Kind)
				v.Content = &pb.MessageContent{}
				if err := proto.Unmarshal(b.Content, v.Content); err != nil {
					return err
				}
			}
			res.Blocks = append(res.Blocks, v)
			res.HasMore = b.BlockId < row.LastBlockId
		}
		return nil
	})
	return res, err
}

// A late or missed scan never extends the write window. Drain overdue records,
// reloading each parent in the closing transaction to tolerate racing workers.
func (s *Server) scanStreams(ctx context.Context) {
	for ctx.Err() == nil {
		now := time.Now()
		next := time.Date(now.Year(), now.Month(), now.Day()+1, 0, 0, 0, 0, now.Location())
		if err := s.expireStreams(ctx, now); err != nil {
			slog.WarnContext(ctx, "close overdue bot streams", "error", err)
			next = time.Now().Add(time.Minute)
		}
		select {
		case <-ctx.Done():
			return
		case <-time.After(time.Until(next)):
		}
	}
}

func (s *Server) expireStreams(ctx context.Context, now time.Time) error {
	limit := uint32(64)
	for ctx.Err() == nil {
		var rows []model.Meta
		err := s.db.Select(ctx, &rows, db.Query{ScanShards: true,
			Where: []db.Where{eq("kind", int64(pb.Kind_KIND_MULTI_BLOCK)), eq("is_finished", false), eq("revoked_at_ms", int64(0)), rangeWhere("sent_at_ms", db.LessOrEqual, now.Add(-streamTTL).UnixMilli())},
			Order: []db.Order{{Column: "sent_at_ms"}, {Column: "record_key"}},
			Limit: &limit,
		})
		if err != nil || len(rows) == 0 {
			return err
		}
		for _, row := range rows {
			t := conversationTarget{owner: row.SenderId}
			if row.ConversationId < 0 {
				g, err := db.First[model.GroupStream](ctx, s.db, eq("id", -row.ConversationId))
				if err != nil {
					return err
				}
				if g == nil {
					return fmt.Errorf("missing group for %s", row.Key)
				}
				t.group = g.GroupId
			} else {
				c, err := db.First[model.Conversation](ctx, s.db, eq("id", row.ConversationId))
				if err != nil {
					return err
				}
				if c == nil {
					return fmt.Errorf("missing conversation for %s", row.Key)
				}
				t.peer = c.LowId
				if t.peer == t.owner {
					t.peer = c.HighId
				}
			}
			if _, err = s.finish(ctx, t, row.MsgId, nil, false, true); err != nil {
				return err
			}
		}
	}
	return ctx.Err()
}
