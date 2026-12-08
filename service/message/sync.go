package message

import (
	"cmp"
	"context"
	"fmt"
	"slices"
	"time"

	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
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
	identity, err := s.identity(ctx, req.GetSessionToken(), req.GetPeerId())
	if err != nil {
		return nil, err
	}
	if err := deviceRequired(identity.DeviceId); err != nil {
		return nil, err
	}
	return s.page(ctx, identity.UserId, identity.DeviceId, req.GetPeerId(), req.After, req.GetLimit(), false)
}

func (s *Server) History(ctx context.Context, req *pb.HistoryRequest) (*pb.PageResponse, error) {
	identity, err := s.identity(ctx, req.GetSessionToken(), req.GetPeerId())
	if err != nil {
		return nil, err
	}
	before := req.GetBeforeMsgId()
	return s.page(ctx, identity.UserId, "", req.GetPeerId(), &before, req.GetLimit(), true)
}

func (s *Server) page(ctx context.Context, owner int64, device string, peer int64, bound *int64, requestedLimit uint32, history bool) (*pb.PageResponse, error) {
	limit, err := pageLimit(requestedLimit)
	if err != nil {
		return nil, err
	}
	if bound != nil && *bound < 0 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid page cursor")
	}
	size := limit + 1
	res := &pb.PageResponse{}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		c, err := findConversation(ctx, tx, owner, peer)
		if err != nil || c == nil {
			return err
		}
		var position int64
		if bound != nil {
			position = *bound
		} else {
			previous, err := cursor(ctx, tx, c.Id, owner, device)
			if err != nil {
				return err
			}
			if previous != nil {
				position = previous.SyncedThrough
			}
		}
		where := []db.Where{eq("conversation_id", c.Id)}
		if history {
			if position > 0 {
				where = append(where, rangeWhere("msg_id", db.Less, position))
			}
		} else {
			if position > c.LatestMsgId {
				return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "cursor exceeds latest message")
			}
			where = append(where, rangeWhere("msg_id", db.Greater, position))
		}
		res.Cursor = position
		var rows []model.Meta
		if err := tx.Select(ctx, &rows, db.Query{
			Where: where, Limit: &size, Order: []db.Order{{Column: "msg_id", Descending: history}},
		}); err != nil {
			return err
		}
		if len(rows) > int(limit) {
			res.HasMore = true
			rows = rows[:limit]
		}
		for i := range rows {
			entry, err := getEntry(ctx, tx, owner, &rows[i])
			if err != nil {
				return err
			}
			res.Messages = append(res.Messages, entry)
			res.Cursor = rows[i].MsgId
		}
		return nil
	})
	return res, err
}

func (s *Server) ConfirmSync(ctx context.Context, req *pb.ConfirmSyncRequest) (*pb.CursorResponse, error) {
	identity, err := s.identity(ctx, req.GetSessionToken(), req.GetPeerId())
	if err != nil {
		return nil, err
	}
	if err := deviceRequired(identity.DeviceId); err != nil {
		return nil, err
	}
	position := req.GetSyncedThrough()
	if position < 0 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "invalid sync cursor")
	}
	res := &pb.CursorResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		c, err := findConversation(ctx, tx, identity.UserId, req.PeerId)
		if err != nil {
			return err
		}
		if c == nil || position > c.LatestMsgId {
			return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "cursor exceeds latest message")
		}
		old, err := cursor(ctx, tx, c.Id, identity.UserId, identity.DeviceId)
		if err != nil {
			return err
		}
		res.SyncedThrough = position
		if old == nil {
			_, err = tx.Insert(ctx, &model.Cursor{Key: cursorKey(c.Id, identity.UserId, identity.DeviceId), SyncedThrough: position})
		} else if position > old.SyncedThrough {
			_, err = tx.Update(ctx, old, db.Set{"synced_through": position}, eq("record_key", old.Key))
		} else {
			res.SyncedThrough = old.SyncedThrough
		}
		return err
	})
	return res, err
}

func (s *Server) CheckStatus(ctx context.Context, req *pb.CheckStatusRequest) (*pb.StatusResponse, error) {
	identity, err := s.identity(ctx, req.GetSessionToken(), req.GetPeerId())
	if err != nil {
		return nil, err
	}
	if len(req.GetMsgIds()) == 0 || len(req.GetMsgIds()) > 100 {
		return nil, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "provide 1 to 100 message IDs")
	}
	res := &pb.StatusResponse{CheckedAtMs: time.Now().UnixMilli() - 1}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		c, err := findConversation(ctx, tx, identity.UserId, req.PeerId)
		if err != nil {
			return err
		}
		if c == nil {
			return reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "conversation not found")
		}
		for _, id := range req.MsgIds {
			row, err := db.First[model.Meta](ctx, tx, eq("record_key", key(c.Id, id)))
			if err != nil {
				return err
			}
			if row == nil {
				return reject(pb.ErrorCode_MESSAGE_NOT_FOUND, "message not found")
			}
			res.Messages = append(res.Messages, &pb.EntryStatus{MsgId: id, RevokedAtMs: row.RevokedAtMs})
		}
		return nil
	})
	return res, err
}

func (s *Server) ListConversations(ctx context.Context, req *pb.ListRequest) (*pb.ListResponse, error) {
	identity, err := s.users.InspectSession(ctx, &userpb.InspectSessionRequest{SessionToken: req.GetSessionToken()})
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
		for _, row := range rows {
			peer := row.LowId
			if peer == identity.UserId {
				peer = row.HighId
			}
			c := &pb.Conversation{Id: row.Id, PeerId: peer, LatestMsgId: row.LatestMsgId}
			c.OwnRead, _, err = readState(ctx, tx, row.Id, identity.UserId)
			if err != nil {
				return err
			}
			if identity.DeviceId != "" {
				synced, err := cursor(ctx, tx, row.Id, identity.UserId, identity.DeviceId)
				if err != nil {
					return err
				}
				if synced != nil {
					c.SyncedThrough = synced.SyncedThrough
				}
			}
			res.Conversations = append(res.Conversations, c)
		}
		return nil
	})
	return res, err
}
