package user

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"os"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

const contactPurpose = "airim.contact"

// All user replicas share the deployment's key. A fresh database has its own issuer.
func (s *Server) initDiscovery(ctx context.Context) error {
	s.qrTTL = 24 * time.Hour
	if raw := os.Getenv("AIRIM_CONTACT_QR_TTL"); raw != "" {
		ttl, err := time.ParseDuration(raw)
		if err != nil || ttl < time.Second {
			return fmt.Errorf("invalid AIRIM_CONTACT_QR_TTL")
		}
		s.qrTTL = ttl
	}
	return s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		row, err := db.First[model.DiscoveryKey](ctx, tx, equals("purpose", contactPurpose))
		if err != nil {
			return err
		}
		if row == nil {
			row = &model.DiscoveryKey{Purpose: contactPurpose, Secret: make([]byte, 32)}
			if _, err = rand.Read(row.Secret); err != nil {
				return err
			}
			if _, err = tx.Insert(ctx, row); err != nil {
				return err
			}
		}
		digest := sha256.Sum256(row.Secret)
		s.contactIssuer = hex.EncodeToString(digest[:16])
		s.discoveryKey = row.Secret
		return nil
	})
}

func discoverable(ctx context.Context, tx *db.Tx, owner, id int64) (bool, error) {
	ok, _, err := peerPolicy(ctx, tx, owner, id)
	return ok, err
}

func peerPolicy(ctx context.Context, tx *db.Tx, owner, id int64) (bool, int64, error) {
	if err := requireActiveAccount(ctx, tx, id); err != nil {
		if errors.Is(err, ErrAccountDisabled) {
			return false, 0, nil
		}
		return false, 0, err
	}
	a, _, err := loadPreference(ctx, tx, owner, id, "")
	if err != nil || a.Blocked {
		return false, 0, err
	}
	b, _, err := loadPreference(ctx, tx, id, owner, "")
	return !b.Blocked, a.BlockVersion + b.BlockVersion, err
}

func (s *Server) AllowedPeers(ctx context.Context, req *pb.AllowedPeersRequest) (*pb.AllowedPeersResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "internal method")
	}
	if req.GetUserId() <= 0 || len(req.GetPeerIds()) > 100 {
		return nil, ErrInvalidArgument
	}
	out := &pb.AllowedPeersResponse{}
	err := s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		for _, id := range req.PeerIds {
			ok, version, err := peerPolicy(ctx, tx, req.UserId, id)
			if err != nil {
				return err
			}
			if ok {
				out.PeerIds = append(out.PeerIds, id)
				out.BlockVersions = append(out.BlockVersions, version)
			}
		}
		return nil
	})
	return out, err
}

func (s *Server) cursor(owner int64, query, name string, id int64) string {
	body := strconv.FormatInt(id, 10) + "|" + name
	mac := hmac.New(sha256.New, s.discoveryKey)
	fmt.Fprintf(mac, "search:%d:%s\x00%s", owner, query, body)
	return base64.RawURLEncoding.EncodeToString(mac.Sum([]byte{})) + "." + base64.RawURLEncoding.EncodeToString([]byte(body))
}

func (s *Server) SearchProfiles(ctx context.Context, req *pb.SearchProfilesRequest) (*pb.SearchProfilesResponse, error) {
	owner, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	q, err := checkName(req.GetName())
	if err != nil || !utf8.ValidString(q) || req.GetLimit() > 50 || len(req.GetCursor()) > 256 {
		return nil, ErrInvalidArgument
	}
	limit := int(req.Limit)
	if limit == 0 {
		limit = 20
	}
	name, after := q, int64(0)
	if req.Cursor != "" {
		_, encoded, _ := strings.Cut(req.Cursor, ".")
		data, err := base64.RawURLEncoding.DecodeString(encoded)
		raw, last, _ := strings.Cut(string(data), "|")
		id, e := strconv.ParseInt(raw, 10, 64)
		if err != nil || e != nil || id <= 0 || !strings.HasPrefix(last, q) || !hmac.Equal([]byte(req.Cursor), []byte(s.cursor(owner.Id, q, last, id))) {
			return nil, ErrInvalidArgument
		}
		name, after = last, id
	}
	out := &pb.SearchProfilesResponse{}
	err = s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		// Finish the cursor's same-name bucket before advancing lexicographically.
		size := uint32(64)
		same := after > 0
		for {
			where := []db.Where{{Column: "name", Comparison: db.GreaterOrEqual, Value: name}}
			if same {
				where = []db.Where{equals("name", name), {Column: "id", Comparison: db.Greater, Value: after}}
			} else if after > 0 {
				where[0].Comparison = db.Greater
			}
			var rows []model.User
			if err := tx.Select(ctx, &rows, db.Query{Columns: []string{"id", "name", "avatar_url", "signature", "account"}, Where: where, Order: []db.Order{{Column: "name"}, {Column: "id"}}, Limit: &size}); err != nil {
				return err
			}
			for _, row := range rows {
				if !strings.HasPrefix(row.Name, q) {
					return nil
				}
				name, after = row.Name, row.Id
				if row.Id == owner.Id || strings.HasPrefix(row.Account, "bot:") {
					continue
				}
				ok, err := discoverable(ctx, tx, owner.Id, row.Id)
				if err != nil {
					return err
				}
				if !ok {
					continue
				}
				if len(out.Profiles) == limit {
					last := out.Profiles[limit-1]
					out.NextCursor = s.cursor(owner.Id, q, last.Name, last.Id)
					return nil
				}
				out.Profiles = append(out.Profiles, &pb.Profile{Id: row.Id, Name: row.Name, AvatarUrl: row.AvatarUrl, Signature: row.Signature})
			}
			if len(rows) < int(size) {
				if !same {
					return nil
				}
				same = false
			} else {
				same = true
			}
		}
	})
	return out, err
}

// Derive the same proof on redisplay without persisting the bearer bytes.
func (s *Server) code(row *model.ContactCode) *pb.ContactQRCode {
	mac := hmac.New(sha256.New, s.discoveryKey)
	fmt.Fprintf(mac, "%s:%d:%d:%d:", contactPurpose, row.UserId, row.GeneratedAt, row.ExpiresAt)
	mac.Write(row.Nonce)
	return &pb.ContactQRCode{Version: 1, Purpose: contactPurpose, Issuer: s.contactIssuer, UserId: row.UserId, GeneratedAt: row.GeneratedAt, ExpiresAt: row.ExpiresAt, Proof: mac.Sum(nil)}
}

func (s *Server) IssueContactQR(ctx context.Context, req *pb.IssueContactQRRequest) (*pb.ContactQRResponse, error) {
	owner, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	out := &pb.ContactQRResponse{}
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		row, err := db.First[model.ContactCode](ctx, tx, equals("user_id", owner.Id))
		if err != nil {
			return err
		}
		now := s.now().Unix()
		if row != nil && !req.Refresh && now < row.ExpiresAt {
			out.Code = s.code(row)
			return nil
		}
		exists := row != nil
		row = &model.ContactCode{UserId: owner.Id, GeneratedAt: now, ExpiresAt: now + int64(s.qrTTL/time.Second), Nonce: make([]byte, 32)}
		if _, err = rand.Read(row.Nonce); err != nil {
			return err
		}
		out.Code = s.code(row)
		digest := sha256.Sum256(out.Code.Proof)
		row.ProofHash = digest[:]
		if exists {
			_, err = tx.Update(ctx, row, db.Set{"nonce": row.Nonce, "generated_at": row.GeneratedAt, "expires_at": row.ExpiresAt, "proof_hash": row.ProofHash}, equals("user_id", owner.Id))
		} else {
			_, err = tx.Insert(ctx, row)
		}
		return err
	})
	return out, err
}

func (s *Server) ResolveContactQR(ctx context.Context, req *pb.ResolveContactQRRequest) (*pb.ProfileResponse, error) {
	owner, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	c := req.GetCode()
	invalid := reject(pb.ErrorCode_USER_INVALID_ARGUMENT, "invalid or expired contact QR code")
	if c.GetUserId() <= 0 || proto.Size(c) > 512 || len(c.Proof) != 32 || c.Issuer != s.contactIssuer {
		return nil, invalid
	}
	out := &pb.ProfileResponse{}
	err = s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		row, err := db.First[model.ContactCode](ctx, tx, equals("user_id", c.UserId))
		if err != nil {
			return err
		}
		digest := sha256.Sum256(c.Proof)
		if row == nil || s.now().Unix() >= row.ExpiresAt || !hmac.Equal(row.ProofHash, digest[:]) || !proto.Equal(c, s.code(row)) {
			return invalid
		}
		ok, err := discoverable(ctx, tx, owner.Id, c.UserId)
		if err != nil {
			return err
		}
		if !ok {
			return ErrNotFound
		}
		u, err := db.First[model.User](ctx, tx, equals("id", c.UserId))
		if err != nil {
			return err
		}
		if u == nil {
			return ErrNotFound
		}
		out.Profile = s.toProfile(u)
		return nil
	})
	return out, err
}
