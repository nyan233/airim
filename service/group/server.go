package group

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"os"
	"regexp"
	"strconv"
	"strings"
	"sync/atomic"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/service/group/client/model"
	"github.com/nyan233/airim/service/group/client/pb"
	user "github.com/nyan233/airim/service/user/client"
)

const maxMembers = 100000

var groupID = regexp.MustCompile("^g_[a-f0-9]{32}$")
var requestID = regexp.MustCompile("^[A-Za-z0-9_.-]{8,100}$")

type Server struct {
	db          *db.ORM
	users       *user.Client
	mqtt        *mqtt.Client
	wake        chan struct{}
	directLimit int64

	directTargets, subscriptionTargets, pagedTargets, directMembers atomic.Uint64
}

func NewFromEnv(ctx context.Context) (_ *Server, err error) {
	orm, err := db.Open(ctx)
	if err != nil {
		return nil, err
	}
	defer func() {
		if err != nil {
			_ = orm.Close()
		}
	}()
	limit := int64(100)
	if v := os.Getenv("AIRIM_GROUP_DIRECT_LIMIT"); v != "" {
		limit, err = strconv.ParseInt(v, 10, 64)
		if err != nil || limit < 1 || limit > 100 {
			return nil, fmt.Errorf("AIRIM_GROUP_DIRECT_LIMIT must be between 1 and 100")
		}
	}
	s := &Server{directLimit: limit, db: orm, mqtt: mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR")), wake: make(chan struct{}, 1), users: user.NewClient(os.Getenv("AIRIM_USER_ADDR"))}
	err = s.db.Migrate(ctx,
		`CREATE TABLE IF NOT EXISTS groups_info (id TEXT PRIMARY KEY, name TEXT NOT NULL, description TEXT NOT NULL,
			owner_id INTEGER NOT NULL, member_count INTEGER NOT NULL, muted BOOLEAN NOT NULL, request_id TEXT NOT NULL, fingerprint TEXT NOT NULL)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS groups_create ON groups_info(owner_id, request_id)`,
		`CREATE TABLE IF NOT EXISTS group_members (record_key TEXT PRIMARY KEY, group_id TEXT NOT NULL,
			user_id INTEGER NOT NULL, role INTEGER NOT NULL, muted BOOLEAN NOT NULL)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS group_roster ON group_members(group_id, user_id)`,
		`CREATE INDEX IF NOT EXISTS group_user ON group_members(user_id, group_id)`,
		`CREATE TABLE IF NOT EXISTS group_subscription_state (user_id INTEGER PRIMARY KEY, version INTEGER NOT NULL, pending BOOLEAN NOT NULL)`,
		`CREATE INDEX IF NOT EXISTS group_pending ON group_subscription_state(user_id) WHERE pending`,
		`ALTER TABLE groups_info ADD COLUMN IF NOT EXISTS delivery_mode INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE group_members ADD COLUMN IF NOT EXISTS subscribed BOOLEAN NOT NULL DEFAULT FALSE`,
		`ALTER TABLE group_subscription_state ADD COLUMN IF NOT EXISTS refresh BOOLEAN NOT NULL DEFAULT TRUE`,
		`ALTER TABLE group_subscription_state ADD COLUMN IF NOT EXISTS notify BOOLEAN NOT NULL DEFAULT TRUE`,
		`CREATE INDEX IF NOT EXISTS group_subscription_topics ON group_members(user_id, group_id) WHERE subscribed`,
		`CREATE INDEX IF NOT EXISTS group_promoting ON groups_info(id) WHERE delivery_mode=1`,
	)
	if err != nil {
		return nil, err
	}
	if err = s.promoteExisting(ctx); err != nil {
		return nil, err
	}
	metrics.Register(ctx,
		metrics.Counter("group_direct_targets_total", "Resolved group targets using direct delivery.", func() float64 { return float64(s.directTargets.Load()) }),
		metrics.Counter("group_subscription_targets_total", "Resolved group targets using subscriptions.", func() float64 { return float64(s.subscriptionTargets.Load()) }),
		metrics.Counter("group_paged_targets_total", "Resolved group targets requiring roster pagination.", func() float64 { return float64(s.pagedTargets.Load()) }),
		metrics.Counter("group_direct_members_total", "Members returned for direct delivery.", func() float64 { return float64(s.directMembers.Load()) }),
	)
	return s, nil
}

func (s *Server) Close() { _ = s.db.Close() }

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func memberKey(id string, user int64) string { return fmt.Sprintf("%s:%d", id, user) }

func member(ctx context.Context, from db.Selector, id string, user int64) (*model.Member, error) {
	return db.First[model.Member](ctx, from, eq("record_key", memberKey(id, user)))
}

func authenticate(ctx context.Context, s *Server, token string) (int64, error) {
	identity, err := s.users.Identity(ctx, token)
	return identity.GetUserId(), err
}

func view(row *model.Group) *pb.Group {
	return &pb.Group{GroupId: row.Id, Name: row.Name, Description: row.Description, OwnerId: row.OwnerId, MemberCount: row.MemberCount, Muted: row.Muted}
}

func memberView(row *model.Member) *pb.Member {
	return &pb.Member{UserId: row.UserId, Role: pb.Role(row.Role), Muted: row.Muted}
}

func validProfile(name, description string) bool {
	return name != "" && utf8.ValidString(name) && utf8.RuneCountInString(name) <= 80 &&
		utf8.ValidString(description) && utf8.RuneCountInString(description) <= 500
}

func (s *Server) Create(ctx context.Context, req *pb.CreateRequest) (*pb.GroupResponse, error) {
	owner, err := authenticate(ctx, s, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	name, desc := strings.TrimSpace(req.GetName()), strings.TrimSpace(req.GetDescription())
	if !validProfile(name, desc) || !requestID.MatchString(req.GetRequestId()) {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group profile or request_id")
	}
	fingerprint := fmt.Sprintf("%x", sha256.Sum256([]byte(fmt.Sprintf("%d:%s%s", len(name), name, desc))))
	var id [16]byte
	if _, err := rand.Read(id[:]); err != nil {
		return nil, err
	}
	res := &pb.GroupResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		existing, err := db.First[model.Group](ctx, tx, eq("owner_id", owner), eq("request_id", req.RequestId))
		if err != nil {
			return err
		}
		if existing != nil {
			if existing.Fingerprint != fingerprint {
				return reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "request_id already used for different profile")
			}
			res.Group = view(existing)
			return nil
		}
		row := &model.Group{Id: "g_" + hex.EncodeToString(id[:]), Name: name, Description: desc, OwnerId: owner, MemberCount: 1, RequestId: req.RequestId, Fingerprint: fingerprint}
		if _, err := tx.Insert(ctx, row); err != nil {
			return err
		}
		if _, err := tx.Insert(ctx, &model.Member{Key: memberKey(row.Id, owner), GroupId: row.Id, UserId: owner, Role: int64(pb.Role_ROLE_OWNER)}); err != nil {
			return err
		}
		res.Group = view(row)
		return subscriptionChanged(ctx, tx, owner, false, true)
	})
	if err == nil {
		s.scheduleRefresh()
	}
	return res, err
}

func requireMember(ctx context.Context, tx db.Selector, id string, user int64) (*model.Member, error) {
	if !groupID.MatchString(id) {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group_id")
	}
	row, err := member(ctx, tx, id, user)
	if err == nil && row == nil {
		err = reject(pb.ErrorCode_GROUP_FORBIDDEN, "active group membership required")
	}
	return row, err
}

func (s *Server) Get(ctx context.Context, req *pb.GroupRequest) (*pb.GroupResponse, error) {
	user, err := authenticate(ctx, s, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	res := &pb.GroupResponse{}
	err = s.db.Transact(ctx, true, func(tx *db.Tx) error {
		if _, err := requireMember(ctx, tx, req.GetGroupId(), user); err != nil {
			return err
		}
		row, err := db.First[model.Group](ctx, tx, eq("id", req.GetGroupId()))
		if err != nil {
			return err
		}
		if row == nil {
			return reject(pb.ErrorCode_GROUP_NOT_FOUND, "group not found")
		}
		res.Group = view(row)
		return nil
	})
	return res, err
}

func (s *Server) Update(ctx context.Context, req *pb.UpdateRequest) (*pb.GroupResponse, error) {
	user, err := authenticate(ctx, s, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	res := &pb.GroupResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		actor, err := requireMember(ctx, tx, req.GetGroupId(), user)
		if err != nil {
			return err
		}
		if pb.Role(actor.Role) < pb.Role_ROLE_ADMIN {
			return reject(pb.ErrorCode_GROUP_FORBIDDEN, "administrator required")
		}
		row, err := db.First[model.Group](ctx, tx, eq("id", req.GroupId))
		if err != nil {
			return err
		}
		if row == nil {
			return reject(pb.ErrorCode_GROUP_NOT_FOUND, "group not found")
		}
		set := db.Set{}
		if req.Name != nil {
			row.Name = strings.TrimSpace(*req.Name)
			set["name"] = row.Name
		}
		if req.Description != nil {
			row.Description = strings.TrimSpace(*req.Description)
			set["description"] = row.Description
		}
		if req.Muted != nil {
			row.Muted = *req.Muted
			set["muted"] = row.Muted
		}
		if !validProfile(row.Name, row.Description) {
			return reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group profile")
		}
		res.Group = view(row)
		if len(set) == 0 {
			return nil
		}
		_, err = tx.Update(ctx, row, set, eq("id", row.Id))
		return err
	})
	return res, err
}

func (s *Server) CheckAccess(ctx context.Context, req *pb.AccessRequest) (*pb.AccessResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_GROUP_FORBIDDEN, "internal method")
	}
	if !groupID.MatchString(req.GetGroupId()) || req.GetUserId() <= 0 {
		return nil, reject(pb.ErrorCode_GROUP_INVALID_ARGUMENT, "invalid group or user")
	}
	res := &pb.AccessResponse{}
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		m, err := member(ctx, tx, req.GroupId, req.UserId)
		if err != nil || m == nil {
			return err
		}
		g, err := db.First[model.Group](ctx, tx, eq("id", req.GroupId))
		if err != nil || g == nil {
			return err
		}
		res.CanRead = true
		res.GroupName = g.Name
		res.Role = pb.Role(m.Role)
		res.CanSend = !m.Muted && (!g.Muted || pb.Role(m.Role) >= pb.Role_ROLE_ADMIN)
		return nil
	})
	return res, err
}
