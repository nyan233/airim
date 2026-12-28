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

func chatDefaults(ctx context.Context, from db.Selector, owner int64) (*pb.ChatDefaults, error) {
	row, err := db.First[model.ChatDefaults](ctx, from, equals("user_id", owner))
	if row == nil || err != nil {
		return &pb.ChatDefaults{}, err
	}
	return &pb.ChatDefaults{ShareReadReceipts: row.ShareReadReceipts, E2Ee: row.E2ee}, nil
}

func (s *Server) GetChatDefaults(ctx context.Context, req *pb.GetChatDefaultsRequest) (*pb.ChatDefaultsResponse, error) {
	owner, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	defaults, err := chatDefaults(ctx, s.orm, owner.Id)
	return &pb.ChatDefaultsResponse{Defaults: defaults}, err
}

func (s *Server) SetChatDefaults(ctx context.Context, req *pb.SetChatDefaultsRequest) (*pb.ChatDefaultsResponse, error) {
	owner, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if req == nil || (req.ShareReadReceipts == nil && req.E2Ee == nil) {
		return nil, ErrInvalidArgument
	}
	// Two devices may change different defaults concurrently, even on first use.
	const upsert = `INSERT INTO user_chat_defaults (user_id, share_read_receipts, e2ee)
		VALUES ($1, coalesce($2, false), coalesce($3, false))
		ON CONFLICT (user_id) DO UPDATE SET
			share_read_receipts = coalesce($2, user_chat_defaults.share_read_receipts),
			e2ee = coalesce($3, user_chat_defaults.e2ee)
		RETURNING share_read_receipts, e2ee`
	defaults := &pb.ChatDefaults{}
	_, err = s.orm.ScanRow(ctx, upsert, []any{owner.Id, req.ShareReadReceipts, req.E2Ee}, &defaults.ShareReadReceipts, &defaults.E2Ee)
	return &pb.ChatDefaultsResponse{Defaults: defaults}, err
}

func publicPreference(p model.Preference, defaults *pb.ChatDefaults) *pb.PreferencesResponse {
	out := &pb.ConversationPreferences{
		Pinned: p.Pinned, Muted: p.Muted, Hidden: p.Hidden, Blocked: p.Blocked,
		ShareReadReceipts: defaults.GetShareReadReceipts(), E2Ee: defaults.GetE2Ee(),
	}
	if p.ShareReadReceipts != nil {
		out.ShareReadReceipts, out.ShareReadReceiptsOverridden = *p.ShareReadReceipts, true
	}
	if p.E2ee != nil {
		out.E2Ee, out.E2EeOverridden = *p.E2ee, true
	}
	return &pb.PreferencesResponse{Preferences: out}
}

// Only direct chats between people use account defaults.
func (s *Server) preferenceTarget(ctx context.Context, token string, peer int64, groupID string) (owner int64, direct bool, err error) {
	user, err := s.sessionUser(ctx, token)
	if err != nil {
		return 0, false, err
	}
	if groupID != "" {
		if peer != 0 {
			return 0, false, fmt.Errorf("%w: choose one conversation target", ErrInvalidArgument)
		}
		access, err := s.groups.CheckAccess(ctx, &grouppb.AccessRequest{GroupId: groupID, UserId: user.Id})
		if err != nil {
			return 0, false, err
		}
		if !access.CanRead {
			return 0, false, reject(pb.ErrorCode_USER_FORBIDDEN, "group membership required")
		}
		return user.Id, false, nil
	}
	if peer <= 0 || user.Id == peer {
		return 0, false, fmt.Errorf("%w: invalid peer_id", ErrInvalidArgument)
	}
	target, err := s.store.UserByID(ctx, peer)
	return user.Id, err == nil && !isBotAccount(target.Account), err
}

func conversationSettings(ctx context.Context, tx *db.Tx, owner, peer int64, group string, direct bool) (model.Preference, bool, *pb.ChatDefaults, error) {
	row, exists, err := loadPreference(ctx, tx, owner, peer, group)
	if err != nil || !direct {
		return row, exists, nil, err
	}
	defaults, err := chatDefaults(ctx, tx, owner)
	return row, exists, defaults, err
}

func (s *Server) GetConversationPreferences(ctx context.Context, req *pb.GetConversationPreferencesRequest) (*pb.PreferencesResponse, error) {
	owner, direct, err := s.preferenceTarget(ctx, req.GetSessionToken(), req.GetPeerId(), req.GetGroupId())
	if err != nil {
		return nil, err
	}
	var prefs *pb.PreferencesResponse
	err = s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		row, _, defaults, err := conversationSettings(ctx, tx, owner, req.PeerId, req.GroupId, direct)
		prefs = publicPreference(row, defaults)
		return err
	})
	return prefs, err
}

// A missing field leaves the override untouched. Switching back to the
// account value or explicitly requesting inheritance removes it.
func setOverride(set db.Set, column string, current **bool, value *bool, inherit, fallback bool) {
	if value == nil && !inherit {
		return
	}
	if inherit || *value == fallback {
		value = nil
	}
	*current = value
	set[column] = value
}

func (s *Server) SetConversationPreferences(ctx context.Context, req *pb.SetConversationPreferencesRequest) (*pb.PreferencesResponse, error) {
	if req == nil || (req.InheritShareReadReceipts && req.ShareReadReceipts != nil) || (req.InheritE2Ee && req.E2Ee != nil) {
		return nil, ErrInvalidArgument
	}
	privacy := req.ShareReadReceipts != nil || req.InheritShareReadReceipts || req.E2Ee != nil || req.InheritE2Ee
	if req.GroupId != "" && (req.Blocked != nil || privacy) {
		return nil, fmt.Errorf("%w: private conversation settings", ErrInvalidArgument)
	}
	owner, direct, err := s.preferenceTarget(ctx, req.SessionToken, req.PeerId, req.GroupId)
	if err != nil {
		return nil, err
	}
	if privacy && !direct {
		return nil, ErrInvalidArgument
	}
	var prefs *pb.PreferencesResponse
	var hints []model.PolicyOutbox
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		hints = nil
		row, exists, defaults, err := conversationSettings(ctx, tx, owner, req.PeerId, req.GroupId, direct)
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
		}
		set := db.Set{}
		setOverride(set, "share_read_receipts", &row.ShareReadReceipts, req.ShareReadReceipts, req.InheritShareReadReceipts, defaults.GetShareReadReceipts())
		setOverride(set, "e2ee", &row.E2ee, req.E2Ee, req.InheritE2Ee, defaults.GetE2Ee())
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
		prefs = publicPreference(row, defaults)
		if len(set) == 0 {
			return nil
		}
		// Keep the block history even after unblocking. Visibility checks use it.
		if !row.Pinned && !row.Muted && !row.Hidden && !row.Blocked && row.BlockVersion == 0 && row.ShareReadReceipts == nil && row.E2ee == nil {
			if exists {
				_, err = tx.Delete(ctx, &row, equals("record_key", row.Key))
			}
			return err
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
	return prefs, err
}

// Evaluate both participants' overrides and defaults in the same snapshot.
const chatPolicySQL = `SELECT
	peer.account,
	coalesce(sender.disabled, false) OR coalesce(recipient.disabled, false),
	coalesce(a.blocked, false) OR coalesce(b.blocked, false),
	coalesce(a.block_version, 0) + coalesce(b.block_version, 0),
	coalesce(a.share_read_receipts, da.share_read_receipts, false) AND
	coalesce(b.share_read_receipts, db.share_read_receipts, false),
	coalesce(a.e2ee, da.e2ee, false)
FROM users peer
LEFT JOIN user_account_controls sender ON sender.user_id = $1
LEFT JOIN user_account_controls recipient ON recipient.user_id = peer.id
LEFT JOIN user_conversation_preferences a ON a.record_key = $3
LEFT JOIN user_conversation_preferences b ON b.record_key = $4
LEFT JOIN user_chat_defaults da ON da.user_id = $1
LEFT JOIN user_chat_defaults db ON db.user_id = peer.id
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
		&peerAccount, &disabled, &res.Blocked, &res.BlockVersion, &res.ShareReadReceipts, &res.RequireE2Ee)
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
	res.RequireE2Ee = res.RequireE2Ee && !peerIsBot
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
