package message

import (
	"cmp"
	"context"
	"fmt"
	"slices"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

func rangeWhere(column string, comparison db.Comparison, value int64) db.Where {
	return db.Where{Column: column, Comparison: comparison, Value: value}
}

func pageLimit(limit uint32) (uint32, error) {
	if limit > 50 {
		return 0, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "limit must be at most 50")
	}
	if limit == 0 {
		limit = 25
	}
	return limit, nil
}

func cursorKey(conversation, owner int64, device string) string {
	return fmt.Sprintf("%d:%d:%s", conversation, owner, device)
}

func progressDevice(device string, revision int64) string {
	if device == "" || revision <= 1 {
		return device
	}
	return fmt.Sprintf("group:%d:%s", revision, device)
}
func cursor(ctx context.Context, tx *db.Tx, conversation, owner int64, device string) (*model.Cursor, error) {
	return db.First[model.Cursor](ctx, tx, eq("record_key", cursorKey(conversation, owner, device)))
}

func deviceRequired(device string) error {
	if device == "" {
		return reject(pb.ErrorCode_MESSAGE_DEVICE_REQUIRED, "log in with a device_instance_id")
	}
	return nil
}

func (s *Server) Sync(ctx context.Context, req *pb.SyncRequest) (*pb.PageResponse, error) {
	target, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	if err := deviceRequired(target.device); err != nil {
		return nil, err
	}
	return s.page(ctx, target, req.After, req.GetLimit(), false)
}

func (s *Server) History(ctx context.Context, req *pb.HistoryRequest) (*pb.PageResponse, error) {
	target, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	before := req.GetBeforeMsgId()
	return s.page(ctx, target, &before, req.GetLimit(), true)
}

func (s *Server) page(ctx context.Context, target conversationTarget, bound *int64, requestedLimit uint32, history bool) (*pb.PageResponse, error) {
	limit, err := pageLimit(requestedLimit)
	if err != nil {
		return nil, err
	}
	if bound != nil && *bound < 0 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid page cursor")
	}
	var res *pb.PageResponse
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		c, err := target.find(ctx, tx)
		if err != nil {
			return err
		}
		res = &pb.PageResponse{}
		if c == nil {
			return nil
		}
		return readPage(ctx, tx, target, c, bound, limit, history, res)
	})
	return res, err
}

func readPage(ctx context.Context, tx *db.Tx, target conversationTarget, c *stream, bound *int64, limit uint32, history bool, res *pb.PageResponse) error {
	size := limit + 1
	var position int64
	if bound != nil {
		position = *bound
	} else {
		previous, err := cursor(ctx, tx, c.id, target.owner, progressDevice(target.device, target.joinedRevision))
		if err != nil {
			return err
		}
		if previous != nil {
			position = previous.SyncedThrough
		}
	}
	if !history {
		position = max(position, target.firstVisible-1)
	}
	res.Cursor = position
	if !history && position == c.latest {
		return nil
	}
	where := []db.Where{eq("conversation_id", c.id)}
	if target.firstVisible > 1 {
		where = append(where, rangeWhere("msg_id", db.GreaterOrEqual, target.firstVisible))
	}
	if history {
		if position > 0 {
			where = append(where, rangeWhere("msg_id", db.Less, position))
		}
	} else {
		if position > c.latest {
			return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "cursor exceeds latest message")
		}
		where = append(where, rangeWhere("msg_id", db.Greater, position))
	}
	var rows []*model.Meta
	if err := tx.Select(ctx, &rows, db.Query{
		Columns: []string{"record_key", "msg_id", "sender_id", "sent_at_ms", "revoked_at_ms", "client_msg_id", "kind", "last_block_id"},
		Where:   where, Limit: &size, Order: []db.Order{{Column: "msg_id", Descending: history}},
	}); err != nil {
		return err
	}
	if len(rows) > int(limit) {
		res.HasMore = true
		rows = rows[:limit]
	}
	if len(rows) == 0 {
		return nil
	}
	entries, err := getEntries(ctx, tx, target.owner, target.device, rows)
	if err != nil {
		return err
	}
	res.Messages = entries
	res.Cursor = rows[len(rows)-1].MsgId
	return nil
}

func (s *Server) ConfirmSync(ctx context.Context, req *pb.ConfirmSyncRequest) (*pb.CursorResponse, error) {
	target, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	if err := deviceRequired(target.device); err != nil {
		return nil, err
	}
	position := req.GetSyncedThrough()
	if position < 0 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid sync cursor")
	}
	res := &pb.CursorResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		c, err := target.find(ctx, tx)
		if err != nil {
			return err
		}
		if c == nil || position > c.latest {
			return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "cursor exceeds latest message")
		}
		return confirmPosition(ctx, tx, target, c, position, res)
	})
	return res, err
}

func (s *Server) CheckStatus(ctx context.Context, req *pb.CheckStatusRequest) (*pb.StatusResponse, error) {
	target, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	if req.AfterRevocationSeq != nil {
		if len(req.MsgIds) != 0 || req.GetAfterRevocationSeq() < 0 {
			return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "provide only a nonnegative revocation cursor")
		}
	} else if len(req.GetMsgIds()) == 0 || len(req.GetMsgIds()) > 100 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "provide 1 to 100 message IDs")
	}
	if target.firstVisible > 1 {
		if req.AfterRevocationSeq != nil {
			return nil, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "check visible message ids individually")
		}
		for _, id := range req.MsgIds {
			if id < target.firstVisible {
				return nil, reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "message not found")
			}
		}
	}
	res := &pb.StatusResponse{CheckedAtMs: time.Now().UnixMilli() - 1}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		c, err := target.find(ctx, tx)
		if err != nil {
			return err
		}
		if c == nil {
			return reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "conversation not found")
		}
		if req.AfterRevocationSeq != nil {
			return listRevocations(ctx, tx, c.id, req.GetAfterRevocationSeq(), res)
		}
		var rows []*model.Meta
		if err := tx.Select(ctx, &rows, db.Query{
			Columns: []string{"msg_id", "revoked_at_ms"},
			Where:   []db.Where{eq("conversation_id", c.id), db.In("msg_id", req.MsgIds)},
		}); err != nil {
			return err
		}
		revokedAt := make(map[int64]int64, len(rows))
		for _, row := range rows {
			revokedAt[row.MsgId] = row.RevokedAtMs
		}
		// IN does not preserve request order or repeated IDs.
		for _, id := range req.MsgIds {
			at, ok := revokedAt[id]
			if !ok {
				return reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "message not found")
			}
			res.Messages = append(res.Messages, &pb.EntryStatus{MsgId: id, RevokedAtMs: at})
		}
		return nil
	})
	return res, err
}

func (s *Server) ListConversations(ctx context.Context, req *pb.ListRequest) (*pb.ListResponse, error) {
	identity, err := s.users.Identity(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	limit, err := pageLimit(req.GetLimit())
	if err != nil {
		return nil, err
	}
	if req.GetAfterConversationId() < 0 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid conversation cursor")
	}
	n := limit + 1
	res := &pb.ListResponse{}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		var rows []model.Conversation
		for _, side := range []string{"low_id", "high_id"} {
			var half []model.Conversation
			if err := tx.Select(ctx, &half, db.Query{
				Where: []db.Where{eq(side, identity.UserId), rangeWhere("id", db.Greater, req.GetAfterConversationId())},
				Order: []db.Order{{Column: "id"}}, Limit: &n,
			}); err != nil {
				return err
			}
			rows = append(rows, half...)
		}
		slices.SortFunc(rows, func(a, b model.Conversation) int { return cmp.Compare(a.Id, b.Id) })
		if len(rows) > int(limit) {
			rows = rows[:limit]
			res.NextConversationId = rows[limit-1].Id
		}
		byID := make(map[int64]*pb.Conversation, len(rows))
		for _, row := range rows {
			peer := row.LowId
			if peer == identity.UserId {
				peer = row.HighId
			}
			c := &pb.Conversation{Id: row.Id, PeerId: peer, LatestMsgId: row.LatestMsgId, OwnRead: &pb.ReadState{}}
			byID[row.Id] = c
			res.Conversations = append(res.Conversations, c)
		}
		return loadProgress(ctx, tx, identity.UserId, identity.DeviceId, byID)
	})
	return res, err
}

// Read state is account-wide, but sync cursors belong to a particular device.
func loadProgress(ctx context.Context, tx *db.Tx, owner int64, device string, chats map[int64]*pb.Conversation) error {
	if len(chats) == 0 {
		return nil
	}
	ids := make([]int64, 0, len(chats))
	reads := make(map[string]*pb.ReadState, len(chats))
	cursors := make(map[string]*pb.Conversation, len(chats))
	for id, chat := range chats {
		ids = append(ids, id)
		chat.LatestRevocationSeq = proto.Int64(0)
		reads[key(id, owner)] = chat.OwnRead
		if device != "" {
			cursors[cursorKey(id, owner, progressDevice(device, chat.JoinedRevision))] = chat
		}
	}
	var heads []model.RevocationHead
	if err := tx.Select(ctx, &heads, db.Query{Where: []db.Where{db.In("conversation_id", ids)}}); err != nil {
		return err
	}
	for _, head := range heads {
		chats[head.ConversationId].LatestRevocationSeq = proto.Int64(head.Seq)
	}
	states, err := selectByKeys[model.Read](ctx, tx, "record_key", reads)
	if err != nil {
		return err
	}
	for _, row := range states {
		if err := proto.Unmarshal(row.State, reads[row.Key]); err != nil {
			return err
		}
	}
	positions, err := selectByKeys[model.Cursor](ctx, tx, "record_key", cursors)
	if err != nil {
		return err
	}
	for _, row := range positions {
		cursors[row.Key].SyncedThrough = row.SyncedThrough
	}
	return nil
}

func confirmPosition(ctx context.Context, tx *db.Tx, target conversationTarget, c *stream, position int64, res *pb.CursorResponse) error {
	old, err := cursor(ctx, tx, c.id, target.owner, progressDevice(target.device, target.joinedRevision))
	if err != nil {
		return err
	}
	res.SyncedThrough = position
	if old == nil {
		_, err = tx.Insert(ctx, &model.Cursor{Key: cursorKey(c.id, target.owner, progressDevice(target.device, target.joinedRevision)), SyncedThrough: position})
	} else if position > old.SyncedThrough {
		_, err = tx.Update(ctx, old, db.Set{"synced_through": position}, eq("record_key", old.Key))
	} else {
		res.SyncedThrough = old.SyncedThrough
	}
	return err
}

// BatchSync shares one identity lookup and snapshot. A peer ID is resolved
// relative to the authenticated user, never by trusting a hinted conversation ID.
func (s *Server) BatchSync(ctx context.Context, req *pb.BatchSyncRequest) (*pb.BatchSyncResponse, error) {
	if len(req.GetPositions()) == 0 || len(req.Positions) > 50 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "provide 1 to 50 private conversations")
	}
	identity, err := s.users.Identity(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if err := deviceRequired(identity.DeviceId); err != nil {
		return nil, err
	}
	seen := map[int64]bool{}
	readOnly := true
	for _, pos := range req.Positions {
		if pos.GetPeerId() <= 0 || pos.PeerId == identity.UserId || seen[pos.PeerId] || pos.After < 0 {
			return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid or duplicate private conversation")
		}
		seen[pos.PeerId] = true
		readOnly = readOnly && !pos.ConfirmAfter
	}
	// Keep the same aggregate entry budget as a single Sync response.
	limit := uint32(50 / len(req.Positions))
	res := &pb.BatchSyncResponse{}
	err = s.db.Transact(ctx, readOnly, func(tx *db.Tx) error {
		res.Pages = res.Pages[:0]
		for _, pos := range req.Positions {
			target := conversationTarget{owner: identity.UserId, device: identity.DeviceId, peer: pos.PeerId}
			c, err := target.find(ctx, tx)
			if err != nil {
				return err
			}
			if c == nil || pos.After > c.latest {
				return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid private sync cursor")
			}
			page := new(pb.PageResponse)
			if err := readPage(ctx, tx, target, c, &pos.After, limit, false, page); err != nil {
				return err
			}
			if pos.ConfirmAfter {
				if err := confirmPosition(ctx, tx, target, c, pos.After, new(pb.CursorResponse)); err != nil {
					return err
				}
			}
			res.Pages = append(res.Pages, &pb.PeerPage{PeerId: pos.PeerId, Page: page})
		}
		return nil
	})
	return res, err
}
