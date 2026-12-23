package user

import (
	"context"
	"fmt"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

func equals(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func loadPreference(ctx context.Context, tx *db.Tx, userID, peerID int64, groupID string) (model.Preference, bool, error) {
	var rows []model.Preference
	key := fmt.Sprintf("%d:%d", userID, peerID)
	if groupID != "" {
		key = fmt.Sprintf("%d:%s", userID, groupID)
	}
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

func (s *Server) preferenceTarget(ctx context.Context, token string, peer int64, groupID string) (int64, error) {
	user, err := s.sessionUser(ctx, token)
	if err != nil {
		return 0, err
	}
	if groupID != "" {
		if peer != 0 {
			return 0, fmt.Errorf("%w: choose one conversation target", ErrInvalidArgument)
		}
		access, err := s.groups.CheckAccess(ctx, &grouppb.AccessRequest{GroupId: groupID, UserId: user.Id})
		if err != nil {
			return 0, err
		}
		if !access.CanRead {
			return 0, reject(pb.ErrorCode_USER_FORBIDDEN, "group membership required")
		}
		return user.Id, nil
	}
	if peer <= 0 || user.Id == peer {
		return 0, fmt.Errorf("%w: invalid peer_id", ErrInvalidArgument)
	}
	_, err = s.store.UserByID(ctx, peer)
	return user.Id, err
}

func (s *Server) GetConversationPreferences(ctx context.Context, req *pb.GetConversationPreferencesRequest) (*pb.PreferencesResponse, error) {
	owner, err := s.preferenceTarget(ctx, req.GetSessionToken(), req.GetPeerId(), req.GetGroupId())
	if err != nil {
		return nil, err
	}
	var prefs model.Preference
	err = s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		prefs, _, err = loadPreference(ctx, tx, owner, req.GetPeerId(), req.GetGroupId())
		return err
	})
	return publicPreference(prefs), err
}

func (s *Server) SetConversationPreferences(ctx context.Context, req *pb.SetConversationPreferencesRequest) (*pb.PreferencesResponse, error) {
	if req.GetGroupId() != "" && (req.Blocked != nil || req.ShareReadReceipts != nil) {
		return nil, fmt.Errorf("%w: blocked and share_read_receipts are private conversation settings", ErrInvalidArgument)
	}
	owner, err := s.preferenceTarget(ctx, req.GetSessionToken(), req.GetPeerId(), req.GetGroupId())
	if err != nil {
		return nil, err
	}
	var prefs model.Preference
	var hints []model.PolicyOutbox
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		hints = nil
		row, exists, err := loadPreference(ctx, tx, owner, req.GetPeerId(), req.GetGroupId())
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
		if req.Blocked != nil && *req.Blocked != row.Blocked {
			row.BlockVersion++
			set["block_version"] = row.BlockVersion
			hints, err = policyHints(owner, req.PeerId, s.now().UnixMilli())
			if err != nil {
				return err
			}
		}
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
	if err == nil && len(hints) != 0 {
		s.notifications.Send(ctx, hints, s.deferPolicyHint)
	}
	return publicPreference(prefs), err
}

// A single statement gives all five lookups the same snapshot. Only the peer
// must have a users row. Absent controls and preferences use their Go defaults.
const chatPolicySQL = `SELECT
	peer.account,
	coalesce(sender.disabled, false) OR coalesce(recipient.disabled, false),
	coalesce(a.blocked, false) OR coalesce(b.blocked, false),
	coalesce(a.block_version, 0) + coalesce(b.block_version, 0),
	coalesce(a.share_read_receipts, false) AND coalesce(b.share_read_receipts, false)
FROM users peer
LEFT JOIN user_account_controls sender ON sender.user_id = $1
LEFT JOIN user_account_controls recipient ON recipient.user_id = peer.id
LEFT JOIN user_conversation_preferences a ON a.record_key = $3
LEFT JOIN user_conversation_preferences b ON b.record_key = $4
WHERE peer.id = $2`

func (s *Server) GetChatPolicy(ctx context.Context, req *pb.ChatPolicyRequest) (*pb.ChatPolicyResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "internal method")
	}
	first, second := req.GetUserId(), req.GetPeerId()
	if first <= 0 || second <= 0 || first == second {
		return nil, ErrInvalidArgument
	}
	res := &pb.ChatPolicyResponse{}
	var peerAccount string
	var disabled bool
	found, err := s.orm.ScanRow(ctx, chatPolicySQL,
		[]any{first, second, fmt.Sprintf("%d:%d", first, second), fmt.Sprintf("%d:%d", second, first)},
		&peerAccount, &disabled, &res.Blocked, &res.BlockVersion, &res.ShareReadReceipts)
	if err != nil {
		return nil, err
	}
	if !found {
		return nil, fmt.Errorf("%w: user", ErrNotFound)
	}
	if disabled {
		return nil, ErrAccountDisabled
	}
	peerIsBot := isBotAccount(peerAccount)
	res.PeerIsBot = &peerIsBot
	res.ShareReadReceipts = res.ShareReadReceipts && !res.Blocked
	return res, nil
}

// ListBlockedUsers lists the caller's entire blacklist, independently of contacts.
func (s *Server) ListBlockedUsers(ctx context.Context, req *pb.ListBlockedUsersRequest) (*pb.BlockedUsersResponse, error) {
	owner, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	limit := req.GetLimit()
	if req.GetAfterPeerId() < 0 || limit > 100 {
		return nil, ErrInvalidArgument
	}
	if limit == 0 {
		limit = 25
	}
	size := limit + 1
	out := &pb.BlockedUsersResponse{}
	err = s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		var rows []model.Preference
		if err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{equals("user_id", owner.Id), equals("blocked", true), {Column: "peer_id", Comparison: db.Greater, Value: req.GetAfterPeerId()}}, Order: []db.Order{{Column: "peer_id"}}, Limit: &size}); err != nil {
			return err
		}
		if len(rows) > int(limit) {
			rows = rows[:limit]
			out.NextPeerId = rows[len(rows)-1].PeerId
		}
		for _, row := range rows {
			out.UserIds = append(out.UserIds, row.PeerId)
		}
		return nil
	})
	return out, err
}
