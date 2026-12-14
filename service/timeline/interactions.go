package timeline

import (
	"context"
	"fmt"
	"strconv"
	"strings"

	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/timeline/client/model"
	"github.com/nyan233/airim/service/timeline/client/pb"
)

const (
	like    = "timeline.liked"
	comment = "timeline.commented"
)

func (s *Server) SetLike(ctx context.Context, req *pb.SetLikeRequest) (*pb.InteractionResponse, error) {
	return s.interact(ctx, req, req.GetPostId(), like, req.GetLiked(), "")
}
func (s *Server) AddComment(ctx context.Context, req *pb.AddCommentRequest) (*pb.InteractionResponse, error) {
	if strings.TrimSpace(req.GetText()) == "" || !validText(req.Text, 1000) {
		return nil, invalid("comment must contain 1–1000 characters")
	}
	return s.interact(ctx, req, req.PostId, comment, true, req.Text)
}

func (s *Server) interact(ctx context.Context, req mutation, id, kind string, active bool, text string) (*pb.InteractionResponse, error) {
	out := &pb.InteractionResponse{}
	err := s.write(ctx, req, out, func(q *query) error {
		p, end, err := q.requirePost(id)
		if err != nil {
			return err
		}
		owner := p.AuthorId
		if kind == like && owner == q.viewer {
			return forbidden()
		}
		a, err := q.account(owner)
		if err != nil {
			return err
		}
		access, err := q.eligibility(owner, q.viewer)
		if err != nil {
			return err
		}
		var current *model.Interaction
		var key string
		if kind == like {
			out.Liked = active
			key = fmt.Sprintf("%s:%d", id, q.viewer)
			current, err = db.First[model.Interaction](ctx, q.tx, eq("record_key", key))
			if err != nil {
				return err
			}
			if (current != nil && current.Active) == active {
				return nil
			}
		} else {
			key, err = randomID()
			if err != nil {
				return err
			}
		}
		now := s.now().UnixMilli()
		if end > 0 && now >= end {
			return unavailable()
		}
		q.dirty[owner] = true
		seq := p.InteractionSeq + 1
		r, err := q.tx.Update(ctx, p, db.Set{"interaction_seq": seq}, eq("post_id", id), eq("interaction_seq", p.InteractionSeq), eq("revoked_at_ms", int64(0)))
		if err != nil {
			return err
		}
		if r.RowsAffected != 1 {
			return db.ErrTransactionConflict
		}
		if !active {
			if _, err = q.tx.Update(ctx, current, db.Set{"active": false}, eq("record_key", key)); err != nil {
				return err
			}
			if _, err = q.tx.Update(ctx, &model.Notification{}, db.Set{"active": false}, eq("notification_id", current.NotificationId)); err != nil {
				return err
			}
			return q.queue("timeline.notifications.changed", owner, owner, id, "")
		}
		row := &model.Interaction{RecordKey: key, PostId: id, ActorId: q.viewer, Kind: kind, CreatedAtMs: now, Seq: seq, Active: true, ContentText: text}
		if kind == comment {
			out.Comment = interactionView(row)
		}
		if owner != q.viewer {
			row.NotificationId, err = randomID()
			if err != nil {
				return err
			}
			a.LatestSeq++
			n := &model.Notification{NotificationId: row.NotificationId, RecipientId: owner, ActorId: q.viewer, Seq: a.LatestSeq,
				PostId: id, InteractionKey: key, Kind: kind, CreatedAtMs: now, Active: true,
				FriendshipVersion: access.friendship, BlockVersion: access.block, PermissionVersion: access.permission}
			if _, err = q.tx.Insert(ctx, n); err != nil {
				return err
			}
			if err = q.queue(kind, owner, owner, id, n.NotificationId); err != nil {
				return err
			}
		}
		if current == nil {
			_, err = q.tx.Insert(ctx, row)
		} else {
			_, err = q.tx.Update(ctx, current, db.Set{"seq": seq, "created_at_ms": now, "active": true, "notification_id": row.NotificationId}, eq("record_key", key))
		}
		return err
	})
	return out, err
}

func interactionView(i *model.Interaction) *pb.Interaction {
	out := &pb.Interaction{ActorId: i.ActorId, CreatedAtMs: i.CreatedAtMs}
	if i.Kind == comment {
		out.CommentId = i.RecordKey
		out.Text = i.ContentText
	}
	return out
}

func (q *query) interactions(p *model.Post, kind string, after, upper int64, visit func(*model.Interaction) bool) error {
	size := uint32(100)
	for after < upper {
		filters := []db.Where{eq("post_id", p.PostId), eq("active", true),
			{Column: "seq", Comparison: db.Greater, Value: after}, {Column: "seq", Comparison: db.LessOrEqual, Value: upper}}
		if kind != "" {
			filters = append(filters, eq("kind", kind))
		}
		var rows []model.Interaction
		if err := q.tx.Select(q.ctx, &rows, db.Query{Where: filters, Order: []db.Order{{Column: "seq"}}, Limit: &size}); err != nil {
			return err
		}
		for i := range rows {
			row := &rows[i]
			after = row.Seq
			ok, err := q.interactionVisible(p.AuthorId, row.ActorId)
			if err != nil {
				return err
			}
			if ok && !visit(row) {
				return nil
			}
		}
		if len(rows) < int(size) {
			break
		}
	}
	return nil
}

func (s *Server) ListLikes(ctx context.Context, req *pb.ListInteractionsRequest) (*pb.InteractionsResponse, error) {
	return s.listInteractions(ctx, req, like)
}
func (s *Server) ListComments(ctx context.Context, req *pb.ListInteractionsRequest) (*pb.InteractionsResponse, error) {
	return s.listInteractions(ctx, req, comment)
}
func (s *Server) listInteractions(ctx context.Context, req *pb.ListInteractionsRequest, kind string) (*pb.InteractionsResponse, error) {
	limit, err := pageSize(req.GetLimit())
	if err != nil {
		return nil, err
	}
	out := &pb.InteractionsResponse{}
	err = s.read(ctx, req, func(q *query) error {
		p, end, err := q.requirePost(req.GetPostId())
		if err != nil {
			return err
		}
		out.ServerNowMs, out.VisibleUntilMs = q.at, end
		scope := kind + "/" + p.PostId
		upper, after := p.InteractionSeq, int64(0)
		if req.Cursor != "" {
			var raw string
			upper, raw, err = q.parseCursor(scope, req.Cursor)
			if err != nil {
				return err
			}
			after, err = strconv.ParseInt(raw, 10, 64)
			if err != nil {
				return invalid("invalid cursor")
			}
		}
		return q.interactions(p, kind, after, upper, func(i *model.Interaction) bool {
			if len(out.Items) == limit {
				out.NextCursor = q.cursor(scope, upper, fmt.Sprintf("%020d", after))
				return false
			}
			out.Items = append(out.Items, interactionView(i))
			after = i.Seq
			return true
		})
	})
	return out, err
}
