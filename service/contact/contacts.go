package contact

import (
	"cmp"
	"context"
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"slices"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/contact/client/model"
	"github.com/nyan233/airim/service/contact/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

const (
	pending  = int64(pb.State_STATE_PENDING)
	accepted = int64(pb.State_STATE_ACCEPTED)
	declined = int64(pb.State_STATE_DECLINED)
	removed  = int64(pb.State_STATE_REMOVED)
)

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func pairKey(a, b int64) string { return fmt.Sprintf("%d:%d", min(a, b), max(a, b)) }

func view(row *model.Pair, owner int64) *pb.Contact {
	c := &pb.Contact{RequestedBy: row.RequestedBy, ApplicationVersion: row.ApplicationVersion, State: pb.State(row.State)}
	if owner == row.LowId {
		c.PeerId, c.Remark, c.Label = row.HighId, row.LowRemark, row.LowLabel
	} else {
		c.PeerId, c.Remark, c.Label = row.LowId, row.HighRemark, row.HighLabel
	}
	return c
}

func (s *Server) authenticate(ctx context.Context, token string, peerID int64) (int64, error) {
	session, err := s.users.InspectSession(ctx, &userpb.InspectSessionRequest{SessionToken: token})
	if err != nil {
		return 0, err
	}
	if peerID <= 0 || peerID == session.UserId {
		return 0, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "invalid peer_id")
	}
	return session.UserId, nil
}

func (s *Server) allowApplication(ctx context.Context, a, b int64) error {
	policy, err := s.users.GetChatPolicy(ctx, &userpb.ChatPolicyRequest{UserId: a, PeerId: b})
	if err != nil {
		return err
	}
	if policy.Blocked {
		return reject(pb.ErrorCode_CONTACT_FORBIDDEN, "contact application is not allowed")
	}
	return nil
}

func (s *Server) change(ctx context.Context, owner, peer int64, mutate func(*model.Pair) (db.Set, error)) (*pb.ContactResponse, error) {
	response := &pb.ContactResponse{}
	err := s.db.Transact(ctx, false, func(tx *db.Tx) error {
		key := pairKey(owner, peer)
		row, err := db.First[model.Pair](ctx, tx, eq("record_key", key))
		if err != nil {
			return err
		}
		exists := row != nil
		if !exists {
			row = &model.Pair{Key: key, LowId: min(owner, peer), HighId: max(owner, peer)}
		}
		set, err := mutate(row)
		if err != nil {
			return err
		}
		response.Contact = view(row, owner)
		if len(set) == 0 {
			return nil
		}
		if !exists {
			_, err = tx.Insert(ctx, row)
		} else {
			_, err = tx.Update(ctx, row, set, eq("record_key", key))
		}
		if err != nil {
			return err
		}
		var nonce [16]byte
		if _, err := rand.Read(nonce[:]); err != nil {
			return err
		}
		id := "contact-" + hex.EncodeToString(nonce[:])
		for _, pair := range [][2]int64{{owner, peer}, {peer, owner}} {
			if _, err := tx.Insert(ctx, &model.Outbox{Id: fmt.Sprintf("%s-%d", id, pair[0]), UserId: pair[0], PeerId: pair[1], DueAtMs: time.Now().UnixMilli()}); err != nil {
				return err
			}
		}
		return nil
	})
	return response, err
}

func (s *Server) Apply(ctx context.Context, req *pb.PeerRequest) (*pb.ContactResponse, error) {
	peer := req.GetPeerId()
	owner, err := s.authenticate(ctx, req.GetSessionToken(), peer)
	if err != nil {
		return nil, err
	}
	if err := s.allowApplication(ctx, owner, peer); err != nil {
		return nil, err
	}
	return s.change(ctx, owner, peer, func(row *model.Pair) (db.Set, error) {
		if row.State == accepted || row.State == pending {
			return nil, nil
		}
		row.State, row.RequestedBy = pending, owner
		row.ApplicationVersion++
		return db.Set{"state": pending, "requested_by": owner, "application_version": row.ApplicationVersion}, nil
	})
}

func (s *Server) Respond(ctx context.Context, req *pb.RespondRequest) (*pb.ContactResponse, error) {
	peer := req.GetPeerId()
	owner, err := s.authenticate(ctx, req.GetSessionToken(), peer)
	if err != nil {
		return nil, err
	}
	state := declined
	if req.GetAccept() {
		state = accepted
		if err := s.allowApplication(ctx, owner, peer); err != nil {
			return nil, err
		}
	}
	return s.change(ctx, owner, peer, func(row *model.Pair) (db.Set, error) {
		if row.ApplicationVersion == 0 || row.ApplicationVersion != req.GetApplicationVersion() || row.RequestedBy != peer {
			return nil, reject(pb.ErrorCode_CONTACT_NOT_FOUND, "incoming application not found")
		}
		if row.State == state {
			return nil, nil
		}
		if row.State != pending {
			return nil, reject(pb.ErrorCode_CONTACT_CONFLICT, "application is no longer pending")
		}
		row.State = state
		return db.Set{"state": state}, nil
	})
}

func (s *Server) Remove(ctx context.Context, req *pb.PeerRequest) (*pb.ContactResponse, error) {
	peer := req.GetPeerId()
	owner, err := s.authenticate(ctx, req.GetSessionToken(), peer)
	if err != nil {
		return nil, err
	}
	return s.change(ctx, owner, peer, func(row *model.Pair) (db.Set, error) {
		if row.State == 0 || row.State == removed {
			return nil, nil
		}
		row.State = removed
		row.LowRemark, row.LowLabel, row.HighRemark, row.HighLabel = "", "", "", ""
		return db.Set{"state": removed, "low_remark": "", "low_label": "", "high_remark": "", "high_label": ""}, nil
	})
}

func (s *Server) Update(ctx context.Context, req *pb.UpdateRequest) (*pb.ContactResponse, error) {
	peer := req.GetPeerId()
	owner, err := s.authenticate(ctx, req.GetSessionToken(), peer)
	if err != nil {
		return nil, err
	}
	if !utf8.ValidString(req.GetRemark()) || !utf8.ValidString(req.GetLabel()) || utf8.RuneCountInString(req.GetRemark()) > 80 || utf8.RuneCountInString(req.GetLabel()) > 40 {
		return nil, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "invalid remark or label")
	}
	return s.change(ctx, owner, peer, func(row *model.Pair) (db.Set, error) {
		if row.State != accepted {
			return nil, reject(pb.ErrorCode_CONTACT_NOT_FOUND, "contact not found")
		}
		prefix, remark, label := "low_", &row.LowRemark, &row.LowLabel
		if owner == row.HighId {
			prefix, remark, label = "high_", &row.HighRemark, &row.HighLabel
		}
		set := db.Set{}
		if req.Remark != nil {
			*remark = *req.Remark
			set[prefix+"remark"] = *remark
		}
		if req.Label != nil {
			*label = *req.Label
			set[prefix+"label"] = *label
		}
		return set, nil
	})
}

func (s *Server) List(ctx context.Context, req *pb.ListRequest) (*pb.ListResponse, error) {
	identity, err := s.users.InspectSession(ctx, &userpb.InspectSessionRequest{SessionToken: req.GetSessionToken()})
	if err != nil {
		return nil, err
	}
	state := int64(req.GetState())
	if state == 0 {
		state = accepted
	}
	if state < pending || state > removed || req.GetLimit() > 100 || req.GetAfterPeerId() < 0 {
		return nil, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "invalid list filters")
	}
	limit := req.GetLimit()
	if limit == 0 {
		limit = 50
	}
	queryLimit := limit + 1
	result := &pb.ListResponse{}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		for _, side := range [][2]string{{"low_id", "high_id"}, {"high_id", "low_id"}} {
			var rows []model.Pair
			if err := tx.Select(ctx, &rows, db.Query{
				Where: []db.Where{eq(side[0], identity.UserId), eq("state", state), {Column: side[1], Comparison: db.Greater, Value: req.GetAfterPeerId()}},
				Order: []db.Order{{Column: side[1]}}, Limit: &queryLimit,
			}); err != nil {
				return err
			}
			for i := range rows {
				result.Contacts = append(result.Contacts, view(&rows[i], identity.UserId))
			}
		}
		return nil
	})
	slices.SortFunc(result.Contacts, func(a, b *pb.Contact) int { return cmp.Compare(a.PeerId, b.PeerId) })
	if len(result.Contacts) > int(limit) {
		result.Contacts = result.Contacts[:limit]
		result.NextPeerId = result.Contacts[limit-1].PeerId
	}
	return result, err
}

func (s *Server) CheckRelationship(ctx context.Context, req *pb.RelationshipRequest) (*pb.RelationshipResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_CONTACT_FORBIDDEN, "internal method")
	}
	if req.GetUserId() <= 0 || req.GetPeerId() <= 0 || req.GetUserId() == req.GetPeerId() {
		return nil, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "invalid pair")
	}
	row, err := db.First[model.Pair](ctx, s.db, eq("record_key", pairKey(req.GetUserId(), req.GetPeerId())))
	return &pb.RelationshipResponse{Accepted: row != nil && row.State == accepted}, err
}
