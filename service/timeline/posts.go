package timeline

import (
	"bytes"
	"context"
	"fmt"
	"image/png"
	"net/url"
	"strings"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	mediapb "github.com/nyan233/airim/service/media/client/pb"
	"github.com/nyan233/airim/service/timeline/client/model"
	"github.com/nyan233/airim/service/timeline/client/pb"
	"google.golang.org/protobuf/proto"
)

func validText(s string, max int) bool {
	return utf8.ValidString(s) && utf8.RuneCountInString(s) <= max
}
func references(content *pb.PostContent) ([]model.Reference, error) {
	if content == nil || proto.Size(content) > 16<<10 {
		return nil, invalid("invalid post size")
	}
	var refs []model.Reference
	switch {
	case content.GetImageText() != nil:
		v := content.GetImageText()
		if !validText(v.Text, 3000) || len(v.ImageIds) > 9 || (strings.TrimSpace(v.Text) == "" && len(v.ImageIds) == 0) {
			return nil, invalid("supply text or up to nine images")
		}
		for i, id := range v.ImageIds {
			refs = append(refs, model.Reference{ResourceId: id, Purpose: "image", Position: int64(i)})
		}
	case content.GetLink() != nil:
		v := content.GetLink()
		u, err := url.Parse(v.Url)
		if err != nil || (u.Scheme != "https" && u.Scheme != "http") || u.Hostname() == "" || u.User != nil || len(v.Url) > 2048 || !validText(v.Caption, 3000) || !validText(v.Title, 512) || !validText(v.Description, 2048) {
			return nil, invalid("invalid link")
		}
		if len(v.LogoPng) > 0 {
			logo, err := png.DecodeConfig(bytes.NewReader(v.LogoPng))
			if err != nil || len(v.LogoPng) > 4096 || logo.Width > 128 || logo.Height > 128 {
				return nil, invalid("invalid link logo")
			}
		}
	case content.GetVideo() != nil:
		v := content.GetVideo()
		if v.DurationMs <= 0 || !validText(v.Caption, 3000) {
			return nil, invalid("invalid video")
		}
		refs = append(refs, model.Reference{ResourceId: v.VideoId, Purpose: "video"})
		if v.CoverId != "" {
			refs = append(refs, model.Reference{ResourceId: v.CoverId, Purpose: "cover"})
		}
	default:
		return nil, invalid("one content type required")
	}
	seen := map[string]bool{}
	for _, r := range refs {
		if r.ResourceId == "" || seen[r.ResourceId] {
			return nil, invalid("missing or repeated resource")
		}
		seen[r.ResourceId] = true
	}
	return refs, nil
}

// CheckAttachment verifies the video owner and readiness. media records a
// cover only after verifying its owner, purpose and readiness at reservation.
// Older videos without a linked cover may still refer to a standalone image.
func (q *query) checkAssets(refs []model.Reference, coverID string) error {
	var verifiedCover string
	for _, ref := range refs {
		if ref.Purpose == "cover" && verifiedCover != "" && ref.ResourceId == verifiedCover {
			continue
		}
		res, err := q.media.CheckAttachment(q.ctx, &mediapb.CheckAttachmentRequest{ResourceId: ref.ResourceId, UserId: q.viewer})
		if err != nil {
			return err
		}
		a := res.GetAsset()
		prefix := "image/"
		if ref.Purpose == "video" {
			prefix = "video/"
			verifiedCover = a.GetCoverFileId()
			if verifiedCover != "" && verifiedCover != coverID {
				return invalid("video cover mismatch")
			}
		}
		if !a.GetReady() || a.ResourceId != ref.ResourceId || a.Mode != mediapb.Mode_MODE_SERVER_ENCRYPTED || !strings.HasPrefix(a.MediaType, prefix) || a.Size <= 0 || a.Size > 100<<20 {
			return invalid("invalid timeline attachment")
		}
	}
	return nil
}

func (s *Server) PublishPost(ctx context.Context, req *pb.PublishPostRequest) (*pb.PostResponse, error) {
	// Keep only a reference in the operation log. Replays always read current visibility.
	receipt := &pb.PostResponse{}
	err := s.write(ctx, req, receipt, func(q *query) error {
		refs, err := references(req.Content)
		if err != nil {
			return err
		}
		if err = q.checkAssets(refs, req.Content.GetVideo().GetCoverId()); err != nil {
			return err
		}
		id, err := randomID()
		if err != nil {
			return err
		}
		raw, err := proto.Marshal(req.Content)
		if err != nil {
			return err
		}
		clock, err := db.First[model.Clock](ctx, q.tx, eq("record_key", "feed"))
		if err != nil {
			return err
		}
		if clock == nil {
			return fmt.Errorf("feed clock missing")
		}
		r, err := q.tx.Update(ctx, clock, db.Set{"latest_seq": clock.LatestSeq + 1}, eq("record_key", "feed"), eq("latest_seq", clock.LatestSeq))
		if err != nil {
			return err
		}
		if r.RowsAffected != 1 {
			return db.ErrTransactionConflict
		}
		now := s.now().UnixMilli()
		p := &model.Post{PostId: id, AuthorId: q.viewer, Version: 1, PublishedAtMs: now, PublishedSeq: clock.LatestSeq + 1, Content: raw, SortKey: fmt.Sprintf("%019d:%s", now, id)}
		if _, err = q.tx.Insert(ctx, p); err != nil {
			return err
		}
		for i := range refs {
			ref := &refs[i]
			ref.RecordKey, ref.PostId = id+":"+ref.ResourceId, id
			if _, err = q.tx.Insert(ctx, ref); err != nil {
				return err
			}
		}
		receipt.Post = &pb.Post{PostId: id}
		return q.queue("timeline.feed.changed", 0, q.viewer, id, "")
	})
	if err != nil {
		return nil, err
	}
	return s.GetPost(ctx, &pb.GetPostRequest{SessionToken: req.SessionToken, PostId: receipt.Post.PostId})
}

func (s *Server) RevokePost(ctx context.Context, req *pb.RevokePostRequest) (*pb.PostResponse, error) {
	out := &pb.PostResponse{}
	err := s.write(ctx, req, out, func(q *query) error {
		p, err := q.post(req.PostId)
		if err != nil {
			return err
		}
		if p == nil || p.AuthorId != q.viewer {
			return unavailable()
		}
		if p.RevokedAtMs == 0 {
			if _, err = q.account(q.viewer); err != nil {
				return err
			}
			q.dirty[q.viewer] = true
			r, err := q.tx.Update(ctx, p, db.Set{"revoked_at_ms": q.at, "version": p.Version + 1, "content": []byte{}}, eq("post_id", p.PostId), eq("version", p.Version))
			if err != nil {
				return err
			}
			if r.RowsAffected != 1 {
				return db.ErrTransactionConflict
			}
			p.RevokedAtMs, p.Version = q.at, p.Version+1
			if _, err = q.tx.Delete(ctx, &model.Reference{}, eq("post_id", p.PostId)); err != nil {
				return err
			}
			if _, err = q.tx.Delete(ctx, &model.Interaction{}, eq("post_id", p.PostId)); err != nil {
				return err
			}
			if _, err = q.tx.Update(ctx, &model.Notification{}, db.Set{"active": false}, eq("post_id", p.PostId)); err != nil {
				return err
			}
			if err = q.queue("timeline.invalidated", 0, q.viewer, p.PostId, ""); err != nil {
				return err
			}
		}
		out.Post = &pb.Post{PostId: p.PostId, AuthorId: q.viewer, Version: p.Version, RevokedAtMs: p.RevokedAtMs}
		return nil
	})
	return out, err
}

func (q *query) view(p *model.Post, end int64) (*pb.Post, error) {
	out := &pb.Post{PostId: p.PostId, AuthorId: p.AuthorId, PublishedAtMs: p.PublishedAtMs, Version: p.Version, VisibleUntilMs: end, Content: &pb.PostContent{}}
	if err := proto.Unmarshal(p.Content, out.Content); err != nil {
		return nil, err
	}
	err := q.interactions(p, "", 0, p.InteractionSeq, func(i *model.Interaction) bool {
		if i.Kind == like {
			out.LikeCount++
			out.Liked = out.Liked || i.ActorId == q.viewer
		} else {
			out.CommentCount++
		}
		return true
	})
	return out, err
}

func (s *Server) GetPost(ctx context.Context, req *pb.GetPostRequest) (*pb.PostResponse, error) {
	out := &pb.PostResponse{}
	err := s.read(ctx, req, func(q *query) error {
		p, end, err := q.requirePost(req.PostId)
		if err != nil {
			return err
		}
		out.ServerNowMs = q.at
		out.Post, err = q.view(p, end)
		return err
	})
	return out, err
}

func (s *Server) AuthorizeMedia(ctx context.Context, req *pb.AuthorizeMediaRequest) (*pb.AuthorizeMediaResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "media" || req.GetViewerId() <= 0 {
		return nil, forbidden()
	}
	out := &pb.AuthorizeMediaResponse{}
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		q := s.query(ctx, tx, req.ViewerId)
		p, _, err := q.requirePost(req.PostId)
		if err != nil {
			return err
		}
		ref, err := db.First[model.Reference](ctx, tx, eq("record_key", p.PostId+":"+req.ResourceId))
		if err != nil {
			return err
		}
		if ref == nil || ref.ResourceId != req.ResourceId || ref.PostId != p.PostId {
			return unavailable()
		}
		out.Allowed = true
		return nil
	})
	return out, err
}
