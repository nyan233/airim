package message

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

type conversationTarget struct {
	owner, peer int64
	group       string
	device      string
	canSend     bool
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
	identity, err := s.users.InspectSession(ctx, &userpb.InspectSessionRequest{SessionToken: req.GetSessionToken()})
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
	return conversationTarget{owner: identity.UserId, group: req.GetGroupId(), device: identity.DeviceId, canSend: access.CanSend}, nil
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
	// Group and private sequences share the meta table. Signed internal IDs
	// keep both namespaces disjoint without changing private conversation IDs.
	return &stream{id: -row.Id, latest: row.LatestMsgId}, nil
}

func (t conversationTarget) create(ctx context.Context, tx *db.Tx) (*stream, error) {
	if t.group == "" {
		row := &model.Conversation{LowId: min(t.owner, t.peer), HighId: max(t.owner, t.peer)}
		inserted, err := tx.Insert(ctx, row, "low_id", "high_id", "latest_msg_id")
		return &stream{id: inserted.LastInsertID}, err
	}
	row := &model.GroupStream{GroupId: t.group}
	inserted, err := tx.Insert(ctx, row, "group_id", "latest_msg_id")
	return &stream{id: -inserted.LastInsertID}, err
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
	identity, err := s.users.InspectSession(ctx, &userpb.InspectSessionRequest{SessionToken: req.GetSessionToken()})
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
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		for _, group := range page.Groups {
			target := conversationTarget{owner: identity.UserId, device: identity.DeviceId, group: group.GroupId}
			conversation, err := target.find(ctx, tx)
			if err != nil {
				return err
			}
			entry := &pb.Conversation{GroupId: group.GroupId, OwnRead: &pb.ReadState{}}
			if conversation != nil {
				entry.LatestMsgId = conversation.latest
				entry.OwnRead, _, err = readState(ctx, tx, conversation.id, target.owner)
				if err != nil {
					return err
				}
				if target.device != "" {
					synced, err := cursor(ctx, tx, conversation.id, target.owner, target.device)
					if err != nil {
						return err
					}
					if synced != nil {
						entry.SyncedThrough = synced.SyncedThrough
					}
				}
			}
			res.Conversations = append(res.Conversations, entry)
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
