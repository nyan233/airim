package timeline

import (
	"context"
	"errors"
	"fmt"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/timeline/client/model"
	"github.com/nyan233/airim/service/timeline/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

type pair struct{ owner, peer int64 }
type access struct{ friendship, block, permission int64 }
type query struct {
	*Server
	hints         []model.Outbox
	ctx           context.Context
	tx            *db.Tx
	viewer, at    int64
	accounts      map[int64]*model.Account
	dirty         map[int64]bool
	permissions   map[pair]*model.Permission
	relationships map[pair]access
	posts         map[string]*model.Post
}

func (s *Server) query(ctx context.Context, tx *db.Tx, viewer int64) *query {
	return &query{Server: s, ctx: ctx, tx: tx, viewer: viewer, at: s.now().UnixMilli(),
		accounts: map[int64]*model.Account{}, dirty: map[int64]bool{}, permissions: map[pair]*model.Permission{}, relationships: map[pair]access{}, posts: map[string]*model.Post{}}
}

func windowEnd(ms int64, w pb.VisibilityWindow) int64 {
	t := time.UnixMilli(ms).UTC()
	var months time.Month
	switch w {
	case pb.VisibilityWindow_WINDOW_ALL:
		return 0
	case pb.VisibilityWindow_WINDOW_3_DAYS:
		return t.Add(72 * time.Hour).UnixMilli()
	case pb.VisibilityWindow_WINDOW_7_DAYS:
		return t.Add(168 * time.Hour).UnixMilli()
	case pb.VisibilityWindow_WINDOW_1_MONTH:
		months = 1
	case pb.VisibilityWindow_WINDOW_6_MONTHS:
		months = 6
	default:
		return -1
	}
	last := time.Date(t.Year(), t.Month()+months+1, 0, 0, 0, 0, 0, time.UTC)
	return time.Date(last.Year(), last.Month(), min(t.Day(), last.Day()), t.Hour(), t.Minute(), t.Second(), t.Nanosecond(), time.UTC).UnixMilli()
}

func (q *query) account(id int64) (*model.Account, error) {
	if a := q.accounts[id]; a != nil {
		return a, nil
	}
	a, err := db.First[model.Account](q.ctx, q.tx, eq("owner_id", id))
	if err != nil {
		return nil, err
	}
	if a == nil {
		a = &model.Account{OwnerId: id, VisibilityWindow: int64(pb.VisibilityWindow_WINDOW_ALL)}
	}
	q.accounts[id] = a
	return a, nil
}

// All writes affecting an author's visibility and inbox fence the same row.
// A concurrent permission change, revoke or interaction retries on conflict.
func (q *query) flush() error {
	for id := range q.dirty {
		a := q.accounts[id]
		if a.Revision == 0 {
			a.Revision = 1
			if _, err := q.tx.Insert(q.ctx, a); err != nil {
				return err
			}
			continue
		}
		r, err := q.tx.Update(q.ctx, a, db.Set{"visibility_window": a.VisibilityWindow, "version": a.Version,
			"updated_at_ms": a.UpdatedAtMs, "latest_seq": a.LatestSeq, "read_through": a.ReadThrough, "revision": a.Revision + 1},
			eq("owner_id", id), eq("revision", a.Revision))
		if err != nil {
			return err
		}
		if r.RowsAffected != 1 {
			return db.ErrTransactionConflict
		}
	}
	return nil
}

func (q *query) permission(author, peer int64) (*model.Permission, error) {
	key := pair{author, peer}
	if p := q.permissions[key]; p != nil {
		return p, nil
	}
	id := fmt.Sprintf("%d:%d", author, peer)
	p, err := db.First[model.Permission](q.ctx, q.tx, eq("record_key", id))
	if err != nil {
		return nil, err
	}
	if p == nil {
		p = &model.Permission{RecordKey: id, OwnerId: author, PeerId: peer, AllowView: true}
	}
	q.permissions[key] = p
	return p, nil
}

func (q *query) friends(a, b int64) (access, error) {
	key := pair{a, b}
	if v, ok := q.relationships[key]; ok {
		return v, nil
	}
	rel, err := q.contacts.CheckRelationship(q.ctx, &contactpb.RelationshipRequest{UserId: a, PeerId: b})
	if err != nil {
		return access{}, err
	}
	v := access{}
	if rel.GetAccepted() {
		policy, err := q.users.GetChatPolicy(q.ctx, &userpb.ChatPolicyRequest{UserId: a, PeerId: b})
		if err != nil {
			var e *rpc.RemoteError
			if errors.As(err, &e) && e.Source == "user" && (e.Code == int32(userpb.ErrorCode_USER_ACCOUNT_DISABLED) || e.Code == int32(userpb.ErrorCode_USER_NOT_FOUND)) {
				return access{}, nil
			}
			return access{}, err
		}
		if policy == nil {
			return access{}, errors.New("missing chat policy")
		}
		if !policy.Blocked {
			v = access{friendship: rel.ApplicationVersion, block: policy.BlockVersion}
		}
	}
	q.relationships[key] = v
	return v, nil
}

// Eligibility intentionally excludes time so authors retain historical interactions.
func (q *query) eligibility(author, peer int64) (access, error) {
	if author == peer {
		return access{friendship: 1}, nil
	}
	v, err := q.friends(peer, author)
	if err != nil || v.friendship == 0 {
		return v, err
	}
	p, err := q.permission(author, peer)
	if err != nil || !p.AllowView {
		return access{}, err
	}
	v.permission = p.Version
	return v, nil
}

func (q *query) post(id string) (*model.Post, error) {
	if p, ok := q.posts[id]; ok {
		return p, nil
	}
	p, err := db.First[model.Post](q.ctx, q.tx, eq("post_id", id))
	if err == nil {
		q.posts[id] = p
	}
	return p, err
}

func (q *query) visible(p *model.Post) (bool, int64, error) {
	if p == nil || p.RevokedAtMs != 0 {
		return false, 0, nil
	}
	if p.AuthorId == q.viewer {
		return true, 0, nil
	}
	v, err := q.eligibility(p.AuthorId, q.viewer)
	if err != nil || v.friendship == 0 {
		return false, 0, err
	}
	a, err := q.account(p.AuthorId)
	if err != nil {
		return false, 0, err
	}
	end := windowEnd(p.PublishedAtMs, pb.VisibilityWindow(a.VisibilityWindow))
	return end == 0 || q.at < end, end, nil
}

func (q *query) requirePost(id string) (*model.Post, int64, error) {
	p, err := q.post(id)
	if err != nil {
		return nil, 0, err
	}
	ok, end, err := q.visible(p)
	if err != nil {
		return nil, 0, err
	}
	if !ok {
		return nil, 0, unavailable()
	}
	return p, end, nil
}

func (q *query) interactionVisible(author, actor int64) (bool, error) {
	if actor == author || actor == q.viewer {
		return true, nil
	}
	// Check the actor's active account as well as both directions of blocking.
	v, err := q.friends(author, actor)
	if err != nil || v.friendship == 0 {
		return false, err
	}
	p, err := q.permission(author, actor)
	if err != nil || !p.AllowView {
		return false, err
	}
	if author == q.viewer {
		return true, nil
	}
	v, err = q.friends(q.viewer, actor)
	return v.friendship != 0, err
}
