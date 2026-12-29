package contact

import (
	"cmp"
	"context"
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"slices"
	"strings"
	"time"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/contact/client/model"
	"github.com/nyan233/airim/service/contact/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

const (
	applicationTTL = 15 * 24 * time.Hour
	pending        = int64(pb.State_STATE_PENDING)
	accepted       = int64(pb.State_STATE_ACCEPTED)
	declined       = int64(pb.State_STATE_DECLINED)
	removed        = int64(pb.State_STATE_REMOVED)
)

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func pairKey(a, b int64) string { return fmt.Sprintf("%d:%d", min(a, b), max(a, b)) }

func view(row *model.Pair, owner int64) *pb.Contact {
	c := &pb.Contact{
		RequestedBy: row.RequestedBy, ApplicationVersion: row.ApplicationVersion, State: pb.State(row.State),
		AppliedAtMs: row.AppliedAtMs, ExpiresAtMs: row.ExpiresAtMs, AcceptedAtMs: row.AcceptedAtMs,
	}
	if owner == row.LowId {
		c.PeerId, c.Remark, c.Label = row.HighId, row.LowRemark, row.LowLabel
	} else {
		c.PeerId, c.Remark, c.Label = row.LowId, row.HighRemark, row.HighLabel
	}
	return c
}

func (s *Server) authenticate(ctx context.Context, token string, peerID int64) (int64, error) {
	session, err := s.users.Identity(ctx, token)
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

func (s *Server) change(ctx context.Context, owner, peer int64, requestID string, mutate func(*model.Pair, int64) (db.Set, error)) (*pb.ContactResponse, error) {
	response := &pb.ContactResponse{}
	var transition int64
	var hints []model.Outbox
	err := s.db.Transact(ctx, false, func(tx *db.Tx) error {
		transition = 0
		hints = nil
		// Look up the operation before checking today's policy or relationship.
		var request *model.ApplicationRequest
		if requestID != "" {
			id := fmt.Sprintf("%d:%s", owner, requestID)
			saved, err := db.First[model.ApplicationRequest](ctx, tx, eq("record_key", id))
			if err != nil {
				return err
			}
			if saved != nil {
				if saved.ContactId != peer {
					return reject(pb.ErrorCode_CONTACT_CONFLICT, "request_id already used for another contact")
				}
				response.Contact = &pb.Contact{}
				return proto.Unmarshal(saved.Result, response.Contact)
			}
			request = &model.ApplicationRequest{RecordKey: id, ContactId: peer}
		}
		key := pairKey(owner, peer)
		row, err := db.First[model.Pair](ctx, tx, eq("record_key", key))
		if err != nil {
			return err
		}
		exists := row != nil
		if !exists {
			row = &model.Pair{Key: key, LowId: min(owner, peer), HighId: max(owner, peer)}
		}
		previous, version := row.State, row.ApplicationVersion
		set, err := mutate(row, s.now().UnixMilli())
		if err != nil {
			return err
		}
		response.Contact = view(row, owner)
		if request != nil {
			request.Result, err = proto.Marshal(response.Contact)
			if err != nil {
				return err
			}
			if _, err = tx.Insert(ctx, request); err != nil {
				return err
			}
		}
		if len(set) == 0 {
			return nil
		}
		if !exists {
			_, err = tx.Insert(ctx, row)
		} else {
			var result db.Result
			result, err = tx.Update(ctx, row, set, eq("record_key", key), eq("state", previous), eq("application_version", version))
			if err == nil && result.RowsAffected != 1 {
				return db.ErrTransactionConflict
			}
		}
		if err != nil {
			return err
		}
		if previous != row.State || version != row.ApplicationVersion {
			transition = row.State
		}
		hints, err = changeHints(row, previous, version, s.now().UnixMilli())
		return err
	})
	// Replayed requests, no-op mutations and failed attempts do not count.
	if err == nil {
		s.notifications.Send(ctx, hints, s.deferHint)
		switch transition {
		case pending:
			s.applications.Add(1)
		case accepted:
			s.approvals.Add(1)
		case declined:
			s.declines.Add(1)
		case removed:
			s.removals.Add(1)
		}
	}
	return response, err
}

func changeHints(row *model.Pair, previous, version, now int64) ([]model.Outbox, error) {
	var hints []model.Outbox
	if row.State == declined {
		return nil, nil
	}
	var nonce [16]byte
	if _, err := rand.Read(nonce[:]); err != nil {
		return nil, err
	}
	for _, target := range []int64{row.LowId, row.HighId} {
		peer := view(row, target).PeerId
		hint := model.Outbox{
			Id: fmt.Sprintf("contact-%s-%d", hex.EncodeToString(nonce[:]), target), UserId: target, PeerId: peer,
			DueAtMs: now, EventType: "contact.changed", ApplicationVersion: row.ApplicationVersion,
		}
		if row.State == pending && row.ApplicationVersion != version && target != row.RequestedBy {
			hint.EventType = "contact.requested"
			hint.DueAtMs = row.AppliedAtMs
			hint.Id = fmt.Sprintf("contact.requested-%d-%d-%d", target, peer, row.ApplicationVersion)
		}
		if previous == pending && row.State == accepted && target == row.RequestedBy {
			hint.EventType = "contact.accepted"
			hint.AcceptedAtMs = row.AcceptedAtMs
			hint.Id = fmt.Sprintf("contact.accepted-%d-%d-%d", target, peer, row.ApplicationVersion)
		}
		hints = append(hints, hint)
	}
	return hints, nil
}

func apply(row *model.Pair, owner, now int64) db.Set {
	if row.State == accepted || (row.State == pending && now < row.ExpiresAtMs) {
		return nil
	}
	row.State, row.RequestedBy = pending, owner
	row.ApplicationVersion++
	row.AppliedAtMs, row.ExpiresAtMs, row.AcceptedAtMs = now, now+applicationTTL.Milliseconds(), 0
	return db.Set{"state": pending, "requested_by": owner, "application_version": row.ApplicationVersion,
		"applied_at_ms": now, "expires_at_ms": row.ExpiresAtMs, "accepted_at_ms": int64(0)}
}

func (s *Server) Apply(ctx context.Context, req *pb.ApplyRequest) (*pb.ContactResponse, error) {
	peer := req.GetContactId()
	owner, err := s.authenticate(ctx, req.GetSessionToken(), peer)
	if err != nil {
		return nil, err
	}
	profile, err := s.users.GetProfile(ctx, &userpb.GetProfileRequest{UserId: peer})
	if err != nil {
		return nil, err
	}
	if profile.GetProfile().GetIsBot() {
		return nil, reject(pb.ErrorCode_CONTACT_FORBIDDEN, "use bot installation")
	}
	id := req.GetRequestId()
	if strings.TrimSpace(id) == "" || len(id) > 128 || !utf8.ValidString(id) {
		return nil, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "request_id required (max 128 bytes)")
	}
	return s.change(ctx, owner, peer, id, func(row *model.Pair, _ int64) (db.Set, error) {
		if err := s.allowApplication(ctx, owner, peer); err != nil {
			return nil, err
		}
		return apply(row, owner, s.now().UnixMilli()), nil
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
	}
	return s.change(ctx, owner, peer, "", func(row *model.Pair, now int64) (db.Set, error) {
		if row.ApplicationVersion == 0 || row.ApplicationVersion != req.GetApplicationVersion() || row.RequestedBy != peer {
			return nil, reject(pb.ErrorCode_CONTACT_NOT_FOUND, "incoming application not found")
		}
		if row.State == state {
			return nil, nil
		}
		if row.State != pending || now >= row.ExpiresAtMs {
			return nil, reject(pb.ErrorCode_CONTACT_CONFLICT, "application is no longer pending")
		}
		if state == accepted {
			if err := s.allowApplication(ctx, owner, peer); err != nil {
				return nil, err
			}
			now = s.now().UnixMilli()
			if now >= row.ExpiresAtMs {
				return nil, reject(pb.ErrorCode_CONTACT_CONFLICT, "application expired")
			}
			row.AcceptedAtMs = now
		}
		row.State = state
		return db.Set{"state": state, "accepted_at_ms": row.AcceptedAtMs}, nil
	})
}

func (s *Server) Remove(ctx context.Context, req *pb.PeerRequest) (*pb.ContactResponse, error) {
	peer := req.GetPeerId()
	owner, err := s.authenticate(ctx, req.GetSessionToken(), peer)
	if err != nil {
		return nil, err
	}
	return s.change(ctx, owner, peer, "", func(row *model.Pair, _ int64) (db.Set, error) {
		if row.State == 0 || row.State == removed {
			return nil, nil
		}
		row.State = removed
		row.AcceptedAtMs = 0
		row.LowRemark, row.LowLabel, row.HighRemark, row.HighLabel = "", "", "", ""
		return db.Set{"state": removed, "accepted_at_ms": int64(0), "low_remark": "", "low_label": "", "high_remark": "", "high_label": ""}, nil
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
	return s.change(ctx, owner, peer, "", func(row *model.Pair, _ int64) (db.Set, error) {
		if row.State != accepted {
			return nil, reject(pb.ErrorCode_CONTACT_NOT_FOUND, "contact not found")
		}
		prefix, remark, label := "low_", &row.LowRemark, &row.LowLabel
		if owner == row.HighId {
			prefix, remark, label = "high_", &row.HighRemark, &row.HighLabel
		}
		set := db.Set{}
		if req.Remark != nil && *req.Remark != *remark {
			*remark = *req.Remark
			set[prefix+"remark"] = *remark
		}
		if req.Label != nil && *req.Label != *label {
			*label = *req.Label
			set[prefix+"label"] = *label
		}
		return set, nil
	})
}

func (s *Server) List(ctx context.Context, req *pb.ListRequest) (*pb.ListResponse, error) {
	identity, err := s.users.Identity(ctx, req.GetSessionToken())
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
	result, err := s.list(ctx, identity.UserId, state, req.GetAfterPeerId(), limit)
	if err != nil {
		return nil, err
	}
	eligible := &userpb.AllowedPeersRequest{UserId: identity.UserId}
	for _, c := range result.Contacts {
		if state == accepted && c.RequestedBy == identity.UserId && c.AcceptedAtMs > 0 {
			eligible.PeerIds = append(eligible.PeerIds, c.PeerId)
		}
	}
	if len(eligible.PeerIds) > 0 {
		allowed, err := s.users.AllowedPeers(ctx, eligible)
		if err != nil {
			return nil, err
		}
		for _, c := range result.Contacts {
			c.CanGreet = slices.Contains(allowed.PeerIds, c.PeerId)
		}
	}
	return result, nil
}

func (s *Server) CheckRelationship(ctx context.Context, req *pb.RelationshipRequest) (*pb.RelationshipResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_CONTACT_FORBIDDEN, "internal method")
	}
	if req.GetUserId() <= 0 || req.GetPeerId() <= 0 || req.GetUserId() == req.GetPeerId() {
		return nil, reject(pb.ErrorCode_CONTACT_INVALID_ARGUMENT, "invalid pair")
	}
	row, err := db.First[model.Pair](ctx, s.db, eq("record_key", pairKey(req.GetUserId(), req.GetPeerId())))
	if row == nil || row.State != accepted {
		return &pb.RelationshipResponse{}, err
	}
	return &pb.RelationshipResponse{Accepted: true, ApplicationVersion: row.ApplicationVersion}, err
}

func (s *Server) Get(ctx context.Context, req *pb.PeerRequest) (*pb.ContactResponse, error) {
	peer := req.GetPeerId()
	owner, err := s.authenticate(ctx, req.GetSessionToken(), peer)
	if err != nil {
		return nil, err
	}
	if err = s.allowApplication(ctx, owner, peer); err != nil {
		return nil, err
	}
	row, err := db.First[model.Pair](ctx, s.db, eq("record_key", pairKey(owner, peer)))
	if err != nil {
		return nil, err
	}
	c := &pb.Contact{PeerId: peer}
	if row != nil {
		c = view(row, owner)
		if row.State == pending && row.ExpiresAtMs <= s.now().UnixMilli() {
			c.State = pb.State_STATE_UNSPECIFIED
		}
		c.CanGreet = row.State == accepted && row.RequestedBy == owner && row.AcceptedAtMs > 0
	}
	return &pb.ContactResponse{Contact: c}, nil
}

func (s *Server) list(ctx context.Context, owner, state, after int64, limit uint32) (*pb.ListResponse, error) {
	queryLimit := limit + 1
	result := &pb.ListResponse{}
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		now := s.now().UnixMilli()
		for _, side := range [][2]string{{"low_id", "high_id"}, {"high_id", "low_id"}} {
			var rows []model.Pair
			where := []db.Where{eq(side[0], owner), eq("state", state), {Column: side[1], Comparison: db.Greater, Value: after}}
			if state == pending {
				where = append(where, db.Where{Column: "expires_at_ms", Comparison: db.Greater, Value: now})
			}
			if err := tx.Select(ctx, &rows, db.Query{
				Where: where,
				Order: []db.Order{{Column: side[1]}}, Limit: &queryLimit,
			}); err != nil {
				return err
			}
			for i := range rows {
				result.Contacts = append(result.Contacts, view(&rows[i], owner))
			}
		}
		return nil
	})
	slices.SortFunc(result.Contacts, func(a, b *pb.Contact) int { return cmp.Compare(a.PeerId, b.PeerId) })
	if len(result.Contacts) > int(limit) {
		result.Contacts = result.Contacts[:limit]
		result.NextPeerId = result.Contacts[limit-1].PeerId
	}
	if err != nil {
		return nil, err
	}
	return result, nil
}
