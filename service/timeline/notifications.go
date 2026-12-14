package timeline

import (
	"context"

	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/timeline/client/model"
	"github.com/nyan233/airim/service/timeline/client/pb"
)

// Versions prevent a removed friend or a previously blocked actor from reviving
// old unread alerts. The author's time window does not expire existing reactions.
func (q *query) validNotification(n *model.Notification) (bool, error) {
	if n == nil || !n.Active || n.RecipientId != q.viewer {
		return false, nil
	}
	p, err := q.post(n.PostId)
	if err != nil || p == nil || p.RevokedAtMs != 0 || p.AuthorId != q.viewer {
		return false, err
	}
	v, err := q.friends(q.viewer, n.ActorId)
	if err != nil || v.friendship == 0 || v.friendship != n.FriendshipVersion || v.block != n.BlockVersion {
		return false, err
	}
	perm, err := q.permission(q.viewer, n.ActorId)
	if err != nil {
		return false, err
	}
	return perm.AllowView && perm.Version == n.PermissionVersion, nil
}

func (q *query) notification(id string) (*model.Notification, bool, error) {
	row, err := db.First[model.Notification](q.ctx, q.tx, eq("notification_id", id), eq("recipient_id", q.viewer))
	if err != nil {
		return nil, false, err
	}
	ok, err := q.validNotification(row)
	return row, ok, err
}

func (s *Server) ListNotifications(ctx context.Context, req *pb.ListNotificationsRequest) (*pb.NotificationsResponse, error) {
	if req.GetBeforeSeq() < 0 || req.GetAfterSeq() < 0 || (req.GetBeforeSeq() > 0 && req.GetAfterSeq() > 0) {
		return nil, invalid("choose after_seq or before_seq")
	}
	limit, err := pageSize(req.GetLimit())
	if err != nil {
		return nil, err
	}
	out := &pb.NotificationsResponse{}
	err = s.read(ctx, req, func(q *query) error {
		a, err := q.account(q.viewer)
		if err != nil {
			return err
		}
		out.ReadThrough, out.LatestSeq = a.ReadThrough, a.LatestSeq
		reverse := req.BeforeSeq > 0
		if !reverse && req.AfterSeq > a.LatestSeq {
			return invalid("notification cursor exceeds inbox")
		}
		// One snapshot for the authoritative unread count and visible page.
		size := uint32(100)
		pos, op := min(req.AfterSeq, a.ReadThrough), db.Greater
		if reverse {
			pos, op = a.LatestSeq+1, db.Less
		}
		for {
			var rows []model.Notification
			filters := []db.Where{eq("recipient_id", q.viewer), eq("active", true), {Column: "seq", Comparison: op, Value: pos}}
			if err = q.tx.Select(ctx, &rows, db.Query{Where: filters, Order: []db.Order{{Column: "seq", Descending: reverse}}, Limit: &size}); err != nil {
				return err
			}
			for i := range rows {
				n := &rows[i]
				pos = n.Seq
				inPage := (!reverse && pos > req.AfterSeq) || (reverse && pos < req.BeforeSeq)
				if pos <= a.ReadThrough && (!inPage || out.HasMore) {
					continue
				}
				ok, err := q.validNotification(n)
				if err != nil {
					return err
				}
				if !ok {
					continue
				}
				if pos > a.ReadThrough {
					out.UnreadCount++
				}
				if !inPage {
					continue
				}
				if len(out.Notifications) >= limit {
					out.HasMore = true
					continue
				}
				item := &pb.Notification{NotificationId: n.NotificationId, Seq: n.Seq, PostId: n.PostId, ActorId: n.ActorId, EventType: n.Kind, CreatedAtMs: n.CreatedAtMs}
				if n.Kind == comment {
					item.CommentId = n.InteractionKey
				}
				out.Notifications = append(out.Notifications, item)
				out.NextSeq = n.Seq
			}
			if len(rows) < int(size) || (reverse && out.HasMore && pos <= a.ReadThrough) {
				break
			}
		}
		if !out.HasMore && !reverse {
			out.NextSeq = a.LatestSeq
		}
		return nil
	})
	return out, err
}

func (s *Server) MarkNotificationsRead(ctx context.Context, req *pb.MarkNotificationsReadRequest) (*pb.NotificationsResponse, error) {
	receipt := &pb.NotificationsResponse{}
	err := s.write(ctx, req, receipt, func(q *query) error {
		a, err := q.account(q.viewer)
		if err != nil {
			return err
		}
		if req.ThroughSeq < 0 || req.ThroughSeq > a.LatestSeq {
			return invalid("invalid read position")
		}
		if req.ThroughSeq > a.ReadThrough {
			a.ReadThrough = req.ThroughSeq
			q.dirty[q.viewer] = true
			if err = q.queue("timeline.notifications.changed", q.viewer, q.viewer, "", ""); err != nil {
				return err
			}
		}
		receipt.ReadThrough = a.ReadThrough
		return nil
	})
	if err != nil {
		return nil, err
	}
	return s.ListNotifications(ctx, &pb.ListNotificationsRequest{SessionToken: req.SessionToken, AfterSeq: receipt.ReadThrough})
}

func (s *Server) CheckVisibility(ctx context.Context, req *pb.CheckVisibilityRequest) (*pb.VisibilityResponse, error) {
	if len(req.GetPostIds())+len(req.GetNotificationIds()) > 100 {
		return nil, invalid("at most 100 references")
	}
	out := &pb.VisibilityResponse{}
	err := s.read(ctx, req, func(q *query) error {
		out.ServerNowMs = q.at
		for _, id := range req.PostIds {
			p, err := q.post(id)
			if err != nil {
				return err
			}
			ok, end, err := q.visible(p)
			if err != nil {
				return err
			}
			v := &pb.Visibility{Id: id, Visible: ok}
			if ok {
				v.Version = p.Version
				v.VisibleUntilMs = end
			}
			out.Posts = append(out.Posts, v)
		}
		for _, id := range req.NotificationIds {
			_, ok, err := q.notification(id)
			if err != nil {
				return err
			}
			out.Notifications = append(out.Notifications, &pb.Visibility{Id: id, Visible: ok})
		}
		return nil
	})
	return out, err
}
