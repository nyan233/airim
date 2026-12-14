package timeline

import (
	"context"
	"encoding/base64"
	"fmt"
	"strconv"
	"strings"

	db "github.com/nyan233/airim/infra/service/database/client"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/timeline/client/model"
	"github.com/nyan233/airim/service/timeline/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

// Sequence gaps can reveal hidden interactions. Encrypt the position and
// bind it to the viewer, method and resource, even across server restarts.
func (q *query) cursor(scope string, upper int64, after string) string {
	data := fmt.Sprintf("%020d/%s", upper, after)
	aad := []byte(fmt.Sprintf("%d/%s", q.viewer, scope))
	return base64.RawURLEncoding.EncodeToString(q.cursors.Seal(nil, nil, []byte(data), aad))
}

func (q *query) parseCursor(scope, raw string) (int64, string, error) {
	if len(raw) > 256 {
		return 0, "", invalid("invalid cursor")
	}
	body, err := base64.RawURLEncoding.Strict().DecodeString(raw)
	if err != nil || strings.ContainsAny(raw, "\r\n") {
		return 0, "", invalid("invalid cursor")
	}
	aad := []byte(fmt.Sprintf("%d/%s", q.viewer, scope))
	data, err := q.cursors.Open(nil, nil, body, aad)
	if err != nil {
		return 0, "", invalid("invalid cursor")
	}
	seq, after, _ := strings.Cut(string(data), "/")
	n, e := strconv.ParseInt(seq, 10, 64)
	if e != nil || n < 0 || after == "" {
		return 0, "", invalid("invalid cursor")
	}
	return n, after, nil
}

func (s *Server) eachFriendPage(ctx context.Context, owner int64, fn func([]*contactpb.Friend) error) error {
	for after := int64(0); ; {
		page, err := s.contacts.ListFriends(ctx, &contactpb.FriendsRequest{UserId: owner, AfterPeerId: after})
		if err != nil {
			return err
		}
		if err = fn(page.Friends); err != nil {
			return err
		}
		if page.NextPeerId == 0 {
			return nil
		}
		if page.NextPeerId <= after {
			return fmt.Errorf("invalid friends cursor")
		}
		after = page.NextPeerId
	}
}

// Batch both directions of the block policy. An omitted friend is never allowed.
func (q *query) feedAuthors() (map[int64]bool, error) {
	authors := map[int64]bool{q.viewer: true}
	err := q.eachFriendPage(q.ctx, q.viewer, func(rows []*contactpb.Friend) error {
		if len(rows) == 0 {
			return nil
		}
		versions := map[int64]int64{}
		request := &userpb.AllowedPeersRequest{UserId: q.viewer}
		for _, row := range rows {
			versions[row.PeerId] = row.ApplicationVersion
			request.PeerIds = append(request.PeerIds, row.PeerId)
		}
		res, err := q.users.AllowedPeers(q.ctx, request)
		if err != nil {
			return err
		}
		if len(res.BlockVersions) != len(res.PeerIds) {
			return fmt.Errorf("incomplete peer policies")
		}
		for i, id := range res.PeerIds {
			if versions[id] <= 0 {
				return fmt.Errorf("unknown relationship")
			}
			authors[id] = true
			q.relationships[pair{q.viewer, id}] = access{friendship: versions[id], block: res.BlockVersions[i]}
		}
		return nil
	})
	return authors, err
}

func (s *Server) ListFeed(ctx context.Context, req *pb.ListFeedRequest) (*pb.FeedResponse, error) {
	return s.feed(ctx, req, 0, req.GetCursor(), req.GetLimit())
}
func (s *Server) ListUserPosts(ctx context.Context, req *pb.ListUserPostsRequest) (*pb.FeedResponse, error) {
	if req.GetAuthorId() <= 0 {
		return nil, invalid("author_id required")
	}
	return s.feed(ctx, req, req.AuthorId, req.Cursor, req.Limit)
}

func (s *Server) feed(ctx context.Context, req sessionRequest, author int64, cursor string, limit uint32) (*pb.FeedResponse, error) {
	size, err := pageSize(limit)
	if err != nil {
		return nil, err
	}
	out := &pb.FeedResponse{}
	err = s.read(ctx, req, func(q *query) error {
		out.ServerNowMs = q.at
		scope := fmt.Sprintf("feed/%d", author)
		var upper int64
		var after string
		var err error
		if cursor != "" {
			upper, after, err = q.parseCursor(scope, cursor)
			if err != nil {
				return err
			}
		} else {
			clock, err := db.First[model.Clock](ctx, q.tx, eq("record_key", "feed"))
			if err != nil {
				return err
			}
			if clock == nil {
				return fmt.Errorf("feed clock missing")
			}
			upper = clock.LatestSeq
		}
		var authors map[int64]bool
		if author == 0 {
			authors, err = q.feedAuthors()
			if err != nil {
				return err
			}
		} else {
			v, err := q.eligibility(author, q.viewer)
			if err != nil || v.friendship == 0 {
				return err
			}
		}
		batch := uint32(32)
		for scanned := 0; scanned < 512; {
			where := []db.Where{eq("revoked_at_ms", int64(0)), {Column: "published_seq", Comparison: db.LessOrEqual, Value: upper}}
			if author != 0 {
				where = append(where, eq("author_id", author))
			}
			if after != "" {
				where = append(where, db.Where{Column: "sort_key", Comparison: db.Less, Value: after})
			}
			var rows []model.Post
			if err := q.tx.Select(ctx, &rows, db.Query{Columns: []string{"post_id", "author_id", "published_at_ms", "sort_key"}, Where: where, Order: []db.Order{{Column: "sort_key", Descending: true}}, Limit: &batch}); err != nil {
				return err
			}
			for i := range rows {
				p := &rows[i]
				scanned++
				if author == 0 && !authors[p.AuthorId] {
					after = p.SortKey
					continue
				}
				ok, end, err := q.visible(p)
				if err != nil {
					return err
				}
				if ok {
					if len(out.Posts) == size {
						out.NextCursor = q.cursor(scope, upper, after)
						return nil
					}
					full, err := q.post(p.PostId)
					if err != nil {
						return err
					}
					view, err := q.view(full, end)
					if err != nil {
						return err
					}
					out.Posts = append(out.Posts, view)
				}
				after = p.SortKey
			}
			if len(rows) < int(batch) {
				return nil
			}
		}
		out.NextCursor = q.cursor(scope, upper, after)
		return nil
	})
	return out, err
}
