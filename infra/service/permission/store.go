package main

import (
	"context"
	"errors"
	"math"
	"slices"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/service/database/client"
	dbpb "github.com/nyan233/airim/infra/service/database/client/pb"
	permission "github.com/nyan233/airim/infra/service/permission/client"
	"github.com/nyan233/airim/infra/service/permission/client/model"
	"github.com/nyan233/airim/infra/service/permission/client/pb"
	"google.golang.org/protobuf/proto"
)

type databaseStore struct{ orm *db.ORM }
type selector interface {
	Select(context.Context, any, db.Query) error
}

func limit(n uint32) *uint32 { return &n }
func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func (s *databaseStore) transaction(ctx context.Context, readOnly bool, fn func(*db.Tx) error) (result error) {
	defer func() {
		// The database service currently transports sokv conflicts as SQL_ERROR.
		// Match that exact diagnostic only; other database failures stay errors.
		var op *db.OperationError
		if !readOnly && errors.As(result, &op) && op.Code == dbpb.Failure_SQL_ERROR && strings.Contains(op.Message, "sokv: transaction conflict; roll back and retry") {
			result = reject(pb.ErrorCode_PERMISSION_VERSION_CONFLICT, "concurrent policy change; reload before updating")
		}
	}()
	var tx *db.Tx
	var err error
	if readOnly {
		tx, err = s.orm.BeginReadOnly(ctx)
	} else {
		tx, err = s.orm.Begin(ctx)
	}
	if err != nil {
		return err
	}
	committed := false
	defer func() {
		if !committed {
			cleanup, cancel := context.WithTimeout(context.Background(), 3*time.Second)
			defer cancel()
			_ = tx.Rollback(cleanup)
		}
	}()
	if !readOnly {
		// Snapshot transactions alone allow role deletion and a new binding to
		// write different tables. This shared row forces one writer to conflict,
		// including across permission processes, so they cannot both commit.
		var revisions []model.Revision
		if err = tx.Select(ctx, &revisions, db.Query{Where: []db.Where{eq("id", "policy")}, Limit: limit(1)}); err != nil {
			return err
		}
		if len(revisions) == 0 {
			_, err = tx.Insert(ctx, &model.Revision{Id: "policy", Version: 1})
		} else {
			if revisions[0].Version == math.MaxInt64 {
				return errors.New("policy revision exhausted")
			}
			_, err = tx.Update(ctx, &model.Revision{}, db.Set{"version": revisions[0].Version + 1}, eq("id", "policy"))
		}
		if err != nil {
			return err
		}
	}
	if err = fn(tx); err != nil {
		return err
	}
	err = tx.Commit(ctx)
	committed = err == nil
	return err
}

func (s *databaseStore) initialize(ctx context.Context) error {
	for _, statement := range schemaStatements {
		if _, err := s.orm.Raw(ctx, statement); err != nil {
			return err
		}
	}
	for attempt := 0; ; attempt++ {
		err := s.initializeRoles(ctx)
		var f *fault
		if attempt >= 4 || !errors.As(err, &f) || f.code != pb.ErrorCode_PERMISSION_VERSION_CONFLICT {
			return err
		}
		timer := time.NewTimer(time.Duration(attempt+1) * 25 * time.Millisecond)
		select {
		case <-ctx.Done():
			timer.Stop()
			return ctx.Err()
		case <-timer.C:
		}
	}
}

func (s *databaseStore) initializeRoles(ctx context.Context) error {
	return s.transaction(ctx, false, func(tx *db.Tx) error {
		for _, builtin := range []struct{ id, name string }{
			{permission.RoleUser, "用户"}, {permission.RoleOperator, "运营"},
			{permission.RoleOps, "运维"}, {permission.RoleAdmin, "管理员"}, {permission.RoleSuperadmin, "超管"},
		} {
			existing, err := readRole(ctx, tx, builtin.id)
			if err != nil {
				return err
			}
			if existing != nil {
				if !existing.Builtin || existing.Deleted || (builtin.id == permission.RoleSuperadmin && !slices.Equal(existing.Permissions, []string{"*"})) {
					return errors.New("invalid built-in permission role")
				}
				continue
			}
			var permissions []string
			if builtin.id == permission.RoleSuperadmin {
				permissions = []string{"*"}
			}
			encoded, err := proto.Marshal(&pb.PermissionSet{Permissions: permissions})
			if err != nil {
				return err
			}
			now := time.Now().UnixMilli()
			if _, err = tx.Insert(ctx, &model.Role{RoleId: builtin.id, Name: builtin.name, Permissions: encoded, Builtin: true, Version: 1, CreatedAtMs: now, UpdatedAtMs: now}); err != nil {
				return err
			}
		}
		return nil
	})
}

func decodeRole(row *model.Role) (*pb.Role, error) {
	permissions := new(pb.PermissionSet)
	if err := proto.Unmarshal(row.Permissions, permissions); err != nil {
		return nil, err
	}
	return &pb.Role{RoleId: row.RoleId, Name: row.Name, Permissions: permissions.Permissions, Builtin: row.Builtin, Version: row.Version, Deleted: row.Deleted, CreatedAtMs: row.CreatedAtMs, UpdatedAtMs: row.UpdatedAtMs}, nil
}

func readRole(ctx context.Context, q selector, id string) (*pb.Role, error) {
	var rows []model.Role
	if err := q.Select(ctx, &rows, db.Query{Where: []db.Where{eq("role_id", id)}, Limit: limit(1)}); err != nil {
		return nil, err
	}
	if len(rows) == 0 {
		return nil, nil
	}
	return decodeRole(&rows[0])
}

func subject(row *model.Subject) *pb.Subject {
	return &pb.Subject{Key: row.SubjectKey, RoleId: row.RoleId, Version: row.Version, UpdatedAtMs: row.UpdatedAtMs}
}

func readSubject(ctx context.Context, q selector, key string) (*pb.Subject, error) {
	var rows []model.Subject
	if err := q.Select(ctx, &rows, db.Query{Where: []db.Where{eq("subject_key", key)}, Limit: limit(1)}); err != nil {
		return nil, err
	}
	if len(rows) == 0 {
		return &pb.Subject{Key: key}, nil
	}
	return subject(&rows[0]), nil
}

func nextVersion(current, expected int64) (int64, error) {
	if current != expected {
		return 0, reject(pb.ErrorCode_PERMISSION_VERSION_CONFLICT, "version changed; reload before updating")
	}
	if current == math.MaxInt64 {
		return 0, errors.New("permission version exhausted")
	}
	return current + 1, nil
}

func (s *databaseStore) putRole(ctx context.Context, req *pb.PutRoleRequest, permissions []string) (*pb.Role, error) {
	if req.RoleId == permission.RoleSuperadmin {
		if !slices.Equal(permissions, []string{"*"}) {
			return nil, invalid("superadmin permissions must be exactly [*]")
		}
	} else if slices.Contains(permissions, "*") {
		return nil, invalid("only superadmin may grant all permissions")
	}
	var result *pb.Role
	err := s.transaction(ctx, false, func(tx *db.Tx) error {
		role, err := readRole(ctx, tx, req.RoleId)
		if err != nil {
			return err
		}
		if role == nil {
			role = &pb.Role{RoleId: req.RoleId, CreatedAtMs: time.Now().UnixMilli()}
		}
		version, err := nextVersion(role.Version, req.ExpectedVersion)
		if err != nil {
			return err
		}
		encoded, err := proto.Marshal(&pb.PermissionSet{Permissions: permissions})
		if err != nil {
			return err
		}
		role.Name, role.Permissions, role.Version, role.Deleted, role.UpdatedAtMs = req.Name, permissions, version, false, time.Now().UnixMilli()
		if req.ExpectedVersion == 0 {
			_, err = tx.Insert(ctx, &model.Role{RoleId: role.RoleId, Name: role.Name, Permissions: encoded, Version: version, CreatedAtMs: role.CreatedAtMs, UpdatedAtMs: role.UpdatedAtMs})
		} else {
			var changed db.Result
			changed, err = tx.Update(ctx, &model.Role{}, db.Set{"name": role.Name, "permissions": encoded, "version": version, "deleted": false, "updated_at_ms": role.UpdatedAtMs}, eq("role_id", role.RoleId), eq("version", req.ExpectedVersion))
			if err == nil && changed.RowsAffected != 1 {
				return reject(pb.ErrorCode_PERMISSION_VERSION_CONFLICT, "role changed")
			}
		}
		result = role
		return err
	})
	if err != nil {
		return nil, err
	}
	return result, nil
}

func (s *databaseStore) deleteRole(ctx context.Context, req *pb.DeleteRoleRequest) (*pb.Role, error) {
	var result *pb.Role
	err := s.transaction(ctx, false, func(tx *db.Tx) error {
		role, err := readRole(ctx, tx, req.RoleId)
		if err != nil {
			return err
		}
		if role == nil {
			return reject(pb.ErrorCode_PERMISSION_NOT_FOUND, "role not found")
		}
		if role.Builtin {
			return reject(pb.ErrorCode_PERMISSION_BUILTIN_ROLE, "built-in roles cannot be deleted")
		}
		version, err := nextVersion(role.Version, req.ExpectedVersion)
		if err != nil {
			return err
		}
		if role.Deleted {
			result = role
			return nil
		}
		var bound []model.Subject
		if err = tx.Select(ctx, &bound, db.Query{Where: []db.Where{eq("role_id", role.RoleId)}, Limit: limit(1)}); err != nil {
			return err
		}
		if len(bound) != 0 {
			return reject(pb.ErrorCode_PERMISSION_ROLE_IN_USE, "remove subject bindings before deleting the role")
		}
		role.Deleted, role.Version, role.UpdatedAtMs = true, version, time.Now().UnixMilli()
		changed, err := tx.Update(ctx, &model.Role{}, db.Set{"deleted": true, "version": version, "updated_at_ms": role.UpdatedAtMs}, eq("role_id", role.RoleId), eq("version", req.ExpectedVersion))
		if err == nil && changed.RowsAffected != 1 {
			return reject(pb.ErrorCode_PERMISSION_VERSION_CONFLICT, "role changed")
		}
		result = role
		return err
	})
	if err != nil {
		return nil, err
	}
	return result, nil
}

func (s *databaseStore) setSubjectRole(ctx context.Context, req *pb.SetSubjectRoleRequest) (*pb.Subject, error) {
	var result *pb.Subject
	err := s.transaction(ctx, false, func(tx *db.Tx) error {
		current, err := readSubject(ctx, tx, req.Key)
		if err != nil {
			return err
		}
		version, err := nextVersion(current.Version, req.ExpectedVersion)
		if err != nil {
			return err
		}
		if req.RoleId != "" {
			role, err := readRole(ctx, tx, req.RoleId)
			if err != nil {
				return err
			}
			if role == nil || role.Deleted {
				return reject(pb.ErrorCode_PERMISSION_NOT_FOUND, "active role not found")
			}
		}
		result = &pb.Subject{Key: req.Key, RoleId: req.RoleId, Version: version, UpdatedAtMs: time.Now().UnixMilli()}
		if current.Version == 0 {
			_, err = tx.Insert(ctx, &model.Subject{SubjectKey: req.Key, RoleId: req.RoleId, Version: version, UpdatedAtMs: result.UpdatedAtMs})
		} else {
			var changed db.Result
			changed, err = tx.Update(ctx, &model.Subject{}, db.Set{"role_id": req.RoleId, "version": version, "updated_at_ms": result.UpdatedAtMs}, eq("subject_key", req.Key), eq("version", req.ExpectedVersion))
			if err == nil && changed.RowsAffected != 1 {
				return reject(pb.ErrorCode_PERMISSION_VERSION_CONFLICT, "subject changed")
			}
		}
		return err
	})
	if err != nil {
		return nil, err
	}
	return result, nil
}

func (s *databaseStore) listRoles(ctx context.Context, req *pb.ListRolesRequest, n uint32) ([]*pb.Role, string, error) {
	var result []*pb.Role
	next := ""
	err := s.transaction(ctx, true, func(tx *db.Tx) error {
		where := []db.Where{{Column: "role_id", Comparison: db.Greater, Value: req.AfterRoleId}}
		if !req.IncludeDeleted {
			where = append(where, eq("deleted", false))
		}
		var rows []model.Role
		if err := tx.Select(ctx, &rows, db.Query{Where: where, Order: []db.Order{{Column: "role_id"}}, Limit: limit(n + 1)}); err != nil {
			return err
		}
		if len(rows) > int(n) {
			rows = rows[:n]
			next = rows[len(rows)-1].RoleId
		}
		for i := range rows {
			role, err := decodeRole(&rows[i])
			if err != nil {
				return err
			}
			result = append(result, role)
		}
		return nil
	})
	if err != nil {
		return nil, "", err
	}
	return result, next, nil
}

func (s *databaseStore) listSubjects(ctx context.Context, after string, n uint32) ([]*pb.Subject, string, error) {
	var result []*pb.Subject
	next := ""
	err := s.transaction(ctx, true, func(tx *db.Tx) error {
		var rows []model.Subject
		if err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{{Column: "subject_key", Comparison: db.Greater, Value: after}}, Order: []db.Order{{Column: "subject_key"}}, Limit: limit(n + 1)}); err != nil {
			return err
		}
		if len(rows) > int(n) {
			rows = rows[:n]
			next = rows[len(rows)-1].SubjectKey
		}
		for i := range rows {
			result = append(result, subject(&rows[i]))
		}
		return nil
	})
	if err != nil {
		return nil, "", err
	}
	return result, next, nil
}

func (s *databaseStore) check(ctx context.Context, req *pb.CheckRequest) (*pb.CheckResponse, error) {
	result := &pb.CheckResponse{AllAllowed: true}
	err := s.transaction(ctx, true, func(tx *db.Tx) error {
		bound, err := readSubject(ctx, tx, req.Key)
		if err != nil {
			return err
		}
		result.SubjectVersion = bound.Version
		var role *pb.Role
		if bound.RoleId != "" {
			role, err = readRole(ctx, tx, bound.RoleId)
			if err != nil {
				return err
			}
		}
		for _, name := range req.Permissions {
			d := &pb.Decision{Permission: name}
			if role != nil && !role.Deleted && (role.RoleId == permission.RoleSuperadmin || slices.Contains(role.Permissions, name)) {
				d.Allowed, d.MatchedRoleId = true, role.RoleId
			} else {
				result.AllAllowed = false
			}
			result.Decisions = append(result.Decisions, d)
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	return result, nil
}

var schemaStatements = []string{
	`CREATE TABLE IF NOT EXISTS permission_revision (id TEXT PRIMARY KEY, version INTEGER NOT NULL)`,
	`CREATE TABLE IF NOT EXISTS permission_roles (role_id TEXT PRIMARY KEY, name TEXT NOT NULL, permissions BLOB NOT NULL, builtin BOOLEAN NOT NULL, version INTEGER NOT NULL, deleted BOOLEAN NOT NULL, created_at_ms INTEGER NOT NULL, updated_at_ms INTEGER NOT NULL)`,
	`CREATE TABLE IF NOT EXISTS permission_subjects (subject_key TEXT PRIMARY KEY, role_id TEXT NOT NULL, version INTEGER NOT NULL, updated_at_ms INTEGER NOT NULL)`,
	`CREATE INDEX IF NOT EXISTS permission_subject_role ON permission_subjects(role_id)`,
}
