package message

import (
	"context"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

type conversationTarget struct {
	owner, peer                               int64
	group, groupName                          string
	device                                    string
	canSend                                   bool
	firstVisible, joinedAfter, joinedRevision int64
}

type targetRequest interface {
	GetSessionToken() string
	GetPeerId() int64
	GetGroupId() string
}

func (s *Server) target(ctx context.Context, req targetRequest) (conversationTarget, error) {
	var t conversationTarget
	if req.GetGroupId() == "" {
		identity, err := s.identity(ctx, req.GetSessionToken(), req.GetPeerId())
		if err != nil {
			return t, err
		}
		return conversationTarget{owner: identity.UserId, peer: req.GetPeerId(), device: identity.DeviceId}, nil
	}
	if req.GetPeerId() != 0 {
		return t, reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, "choose one conversation target")
	}
	identity, err := s.users.Identity(ctx, req.GetSessionToken())
	if err != nil {
		return t, err
	}
	access, err := s.groups.CheckAccess(ctx, &grouppb.AccessRequest{GroupId: req.GetGroupId(), UserId: identity.UserId})
	if err != nil {
		return t, err
	}
	if !access.CanRead {
		return t, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "group membership required")
	}
	return conversationTarget{owner: identity.UserId, group: req.GetGroupId(), device: identity.DeviceId, canSend: access.CanSend, firstVisible: access.Self.GetFirstVisibleMsgId(), joinedAfter: access.Self.GetJoinedAfterMsgId(), joinedRevision: access.Self.GetJoinedRevision(), groupName: access.GroupName}, nil
}

type stream struct{ id, latest int64 }

func (t conversationTarget) find(ctx context.Context, from db.Selector) (*stream, error) {
	if t.group == "" {
		row, err := findConversation(ctx, from, t.owner, t.peer)
		if row == nil || err != nil {
			return nil, err
		}
		return &stream{id: row.Id, latest: row.LatestMsgId}, nil
	}
	row, err := db.First[model.GroupStream](ctx, from, eq("group_id", t.group))
	if row == nil || err != nil {
		return nil, err
	}
	// Group and private sequences share a shard layout. Signed internal IDs
	// keep both namespaces disjoint without changing private conversation IDs.
	return &stream{id: -row.Id, latest: row.LatestMsgId}, nil
}

func (t conversationTarget) create(ctx context.Context, tx *db.Tx) (*stream, error) {
	if t.group == "" {
		return t.createPrivate(ctx, tx, 0)
	}
	row := &model.GroupStream{GroupId: t.group}
	inserted, err := tx.Insert(ctx, row, "group_id", "latest_msg_id")
	return &stream{id: -inserted.LastInsertID}, err
}

func (t conversationTarget) createPrivate(ctx context.Context, tx *db.Tx, latest int64) (*stream, error) {
	row := &model.Conversation{LowId: min(t.owner, t.peer), HighId: max(t.owner, t.peer), LatestMsgId: latest}
	inserted, err := tx.Insert(ctx, row, "low_id", "high_id", "latest_msg_id")
	return &stream{id: inserted.LastInsertID, latest: latest}, err
}

// Every private append advances latest_msg_id in the same transaction as
// inserting the message. An unchanged sequence therefore validates the
// earlier retry-key miss. On a stale sequence, recheck the key under the
// current snapshot. Keep checked immutable across serialization retries.
func advanceCheckedPrivate(ctx context.Context, tx *db.Tx, checked *stream) (*stream, error) {
	if checked == nil {
		return nil, nil
	}
	next := checked.latest + 1
	result, err := tx.Update(ctx, &model.Conversation{}, db.Set{"latest_msg_id": next},
		eq("id", checked.id), eq("latest_msg_id", checked.latest))
	if err != nil || result.RowsAffected == 0 {
		return nil, err
	}
	return &stream{id: checked.id, latest: next}, nil
}

func (t conversationTarget) nextMessage(ctx context.Context, tx *db.Tx, c *stream) (*stream, error) {
	if c == nil {
		if t.group == "" {
			return t.createPrivate(ctx, tx, 1)
		}
		var err error
		c, err = t.create(ctx, tx)
		if err != nil {
			return nil, err
		}
	}
	return c, c.advance(ctx, tx)
}

func (c *stream) advance(ctx context.Context, tx *db.Tx) error {
	c.latest++
	set := db.Set{"latest_msg_id": c.latest}
	if c.id < 0 {
		_, err := tx.Update(ctx, &model.GroupStream{}, set, eq("id", -c.id))
		return err
	}
	_, err := tx.Update(ctx, &model.Conversation{}, set, eq("id", c.id))
	return err
}

func (s *Server) ListGroupConversations(ctx context.Context, req *pb.ListGroupConversationsRequest) (*pb.ListGroupConversationsResponse, error) {
	identity, err := s.users.Identity(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	limit, err := pageLimit(req.GetLimit())
	if err != nil {
		return nil, err
	}
	page, err := s.groups.ListMyGroups(ctx, &grouppb.ListMyGroupsRequest{SessionToken: req.GetSessionToken(), AfterGroupId: req.GetAfterGroupId(), Limit: limit})
	if err != nil {
		return nil, err
	}
	res := &pb.ListGroupConversationsResponse{NextGroupId: page.NextGroupId}
	byGroup := make(map[string]*pb.Conversation, len(page.Groups))
	for _, group := range page.Groups {
		entry := &pb.Conversation{GroupId: group.GroupId, JoinedRevision: group.Self.GetJoinedRevision(), FirstVisibleMsgId: group.Self.GetFirstVisibleMsgId(), JoinedAfterMsgId: group.Self.GetJoinedAfterMsgId(), OwnRead: &pb.ReadState{}, LatestRevocationSeq: proto.Int64(0)}
		byGroup[group.GroupId] = entry
		res.Conversations = append(res.Conversations, entry)
	}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		streams, err := selectByKeys[model.GroupStream](ctx, tx, "group_id", byGroup)
		if err != nil {
			return err
		}
		byID := make(map[int64]*pb.Conversation, len(streams))
		for _, row := range streams {
			entry := byGroup[row.GroupId]
			entry.LatestMsgId = row.LatestMsgId
			byID[-row.Id] = entry
		}
		if err := loadProgress(ctx, tx, identity.UserId, identity.DeviceId, byID); err != nil {
			return err
		}
		for _, c := range byID {
			c.OwnRead = mergeRead(c.OwnRead, nil, c.JoinedAfterMsgId)
			c.SyncedThrough = max(c.SyncedThrough, c.FirstVisibleMsgId-1)
			// Restricted history cannot expose the global revocation log. Use
			// the existing per-ID baseline path for these memberships.
			if c.FirstVisibleMsgId > 1 {
				c.LatestRevocationSeq = nil
			}
		}
		return nil
	})
	return res, err
}

func (s *Server) AuthorizeMedia(ctx context.Context, req *pb.AuthorizeMediaRequest) (*pb.AuthorizeMediaResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "media" {
		return nil, reject(pb.ErrorCode_MESSAGE_FORBIDDEN, "internal method")
	}
	t, err := s.target(ctx, req)
	if err != nil {
		return nil, err
	}
	res := &pb.AuthorizeMediaResponse{}
	if req.MsgId < t.firstVisible {
		return res, nil
	}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		c, err := t.find(ctx, tx)
		if err != nil || c == nil {
			return err
		}
		row, err := db.First[model.Meta](ctx, tx, eq("record_key", key(c.id, req.GetMsgId())))
		if err != nil || row == nil || row.RevokedAtMs != 0 {
			return err
		}
		if pb.Kind(row.Kind) == pb.Kind_KIND_MULTI_BLOCK {
			if req.ResourceId == "" {
				return nil
			}
			block, err := db.First[model.Block](ctx, tx, eq("conversation_id", c.id), eq("msg_id", row.MsgId), eq("resource_id", req.ResourceId))
			res.Allowed = block != nil && !block.IsEnd
			return err
		}
		entry, err := getEntry(ctx, tx, t.owner, t.device, row)
		if err != nil {
			return err
		}
		for _, id := range attachmentIDs(entry.Content) {
			if id == req.GetResourceId() {
				res.Allowed = true
				break
			}
		}
		return nil
	})
	return res, err
}
