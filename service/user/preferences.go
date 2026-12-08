package user

import (
	"context"
	"fmt"

	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

func equals(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func preferenceKey(owner, peer int64) string { return fmt.Sprintf("%d:%d", owner, peer) }

func loadPreference(ctx context.Context, tx *db.Tx, userID, peerID int64) (model.Preference, bool, error) {
	var rows []model.Preference
	key := preferenceKey(userID, peerID)
	err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{equals("record_key", key)}, Limit: limitOne()})
	if len(rows) != 0 {
		return rows[0], true, err
	}
	return model.Preference{Key: key, UserId: userID, PeerId: peerID}, false, err
}

func publicPreference(p model.Preference) *pb.PreferencesResponse {
	return &pb.PreferencesResponse{Preferences: &pb.ConversationPreferences{
		Pinned: p.Pinned, Muted: p.Muted, Hidden: p.Hidden, Blocked: p.Blocked, ShareReadReceipts: p.ShareReadReceipts,
	}}
}

func (s *Server) preferencePair(ctx context.Context, token string, peer int64) (int64, error) {
	user, err := s.sessionUser(ctx, token)
	if err != nil {
		return 0, err
	}
	if peer <= 0 || user.Id == peer {
		return 0, fmt.Errorf("%w: invalid peer_id", ErrInvalidArgument)
	}
	_, err = s.store.UserByID(ctx, peer)
	return user.Id, err
}

func (s *Server) GetConversationPreferences(ctx context.Context, req *pb.GetConversationPreferencesRequest) (*pb.PreferencesResponse, error) {
	owner, err := s.preferencePair(ctx, req.GetSessionToken(), req.GetPeerId())
	if err != nil {
		return nil, err
	}
	var prefs model.Preference
	err = s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		prefs, _, err = loadPreference(ctx, tx, owner, req.GetPeerId())
		return err
	})
	return publicPreference(prefs), err
}

func (s *Server) SetConversationPreferences(ctx context.Context, req *pb.SetConversationPreferencesRequest) (*pb.PreferencesResponse, error) {
	owner, err := s.preferencePair(ctx, req.GetSessionToken(), req.GetPeerId())
	if err != nil {
		return nil, err
	}
	var prefs model.Preference
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		row, exists, err := loadPreference(ctx, tx, owner, req.GetPeerId())
		if err != nil {
			return err
		}
		fields := []struct {
			column  string
			current *bool
			value   *bool
		}{
			{"pinned", &row.Pinned, req.Pinned}, {"muted", &row.Muted, req.Muted},
			{"hidden", &row.Hidden, req.Hidden}, {"blocked", &row.Blocked, req.Blocked},
			{"share_read_receipts", &row.ShareReadReceipts, req.ShareReadReceipts},
		}
		set := db.Set{}
		for _, field := range fields {
			if field.value != nil {
				*field.current = *field.value
				set[field.column] = *field.value
			}
		}
		prefs = row
		if len(set) == 0 {
			return nil
		}
		if exists {
			_, err = tx.Update(ctx, &row, set, equals("record_key", row.Key))
		} else {
			_, err = tx.Insert(ctx, &row)
		}
		return err
	})
	return publicPreference(prefs), err
}

func (s *Server) GetChatPolicy(ctx context.Context, req *pb.ChatPolicyRequest) (*pb.ChatPolicyResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "internal method")
	}
	first, second := req.GetUserId(), req.GetPeerId()
	if first <= 0 || second <= 0 || first == second {
		return nil, ErrInvalidArgument
	}
	if _, err := s.store.UserByID(ctx, second); err != nil {
		return nil, err
	}
	res := &pb.ChatPolicyResponse{}
	err := s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		a, _, err := loadPreference(ctx, tx, first, second)
		if err != nil {
			return err
		}
		b, _, err := loadPreference(ctx, tx, second, first)
		if err != nil {
			return err
		}
		res.Blocked = a.Blocked || b.Blocked
		res.ShareReadReceipts = a.ShareReadReceipts && b.ShareReadReceipts && !res.Blocked
		return nil
	})
	return res, err
}
