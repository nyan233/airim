package main

import (
	"context"
	"errors"
	"log/slog"
	"regexp"
	"sort"
	"strings"
	"sync/atomic"
	"unicode/utf8"

	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/infra/service/permission/client/pb"
)

var (
	roleIDPattern     = regexp.MustCompile(`^[a-z][a-z0-9_-]{0,63}$`)
	permissionPattern = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9_.:/-]{0,127}$`)
)

type fault struct {
	code    pb.ErrorCode
	message string
}

func (f *fault) Error() string                       { return f.message }
func reject(code pb.ErrorCode, message string) error { return &fault{code, message} }

type Server struct {
	store         *databaseStore
	ready         atomic.Bool
	deniedChecks  atomic.Uint64
	allowedChecks atomic.Uint64
}

func resultStatus(err error) *pb.Status {
	s := &pb.Status{Source: "permission"}
	if err == nil {
		return s
	}
	var f *fault
	var remote *rpc.RemoteError
	switch {
	case errors.As(err, &f):
		s.Code, s.Message = f.code, f.message
	case errors.As(err, &remote):
		s.Source, s.Code, s.Message = remote.Source, pb.ErrorCode(remote.Code), remote.Message
	default:
		slog.Error("permission operation failed", "error", err)
		s.Code, s.Message = pb.ErrorCode_PERMISSION_SYSTEM_ERROR, "permission storage unavailable"
	}
	return s
}

func validKey(key string) bool {
	return key != "" && len(key) <= 512 && utf8.ValidString(key) && !strings.ContainsRune(key, 0)
}
func invalid(message string) error { return reject(pb.ErrorCode_PERMISSION_INVALID_ARGUMENT, message) }

func canonicalPermissions(values []string) ([]string, error) {
	if len(values) > 256 {
		return nil, invalid("at most 256 permissions per role")
	}
	set := map[string]bool{}
	for _, value := range values {
		if value != "*" && !permissionPattern.MatchString(value) {
			return nil, invalid("invalid permission name")
		}
		set[value] = true
	}
	result := make([]string, 0, len(set))
	for value := range set {
		result = append(result, value)
	}
	sort.Strings(result)
	return result, nil
}

func pageLimit(value uint32) (uint32, error) {
	if value == 0 {
		return 100, nil
	}
	if value > 500 {
		return 0, invalid("limit must not exceed 500")
	}
	return value, nil
}

func (s *Server) PutRole(ctx context.Context, req *pb.PutRoleRequest) (*pb.RoleResponse, error) {
	res := &pb.RoleResponse{}
	var err error
	if req == nil || !roleIDPattern.MatchString(req.RoleId) || req.ExpectedVersion < 0 || !utf8.ValidString(req.Name) || strings.TrimSpace(req.Name) == "" || len(req.Name) > 256 {
		err = invalid("role_id, name and a nonnegative expected_version are required")
	} else {
		var permissions []string
		permissions, err = canonicalPermissions(req.Permissions)
		if err == nil {
			res.Role, err = s.store.putRole(ctx, req, permissions)
		}
	}
	res.Status = resultStatus(err)
	return res, nil
}

func (s *Server) GetRole(ctx context.Context, req *pb.GetRoleRequest) (*pb.RoleResponse, error) {
	res := &pb.RoleResponse{}
	var err error
	if req == nil || !roleIDPattern.MatchString(req.RoleId) {
		err = invalid("invalid role_id")
	} else {
		err = s.store.transaction(ctx, true, func(tx *db.Tx) error {
			var e error
			res.Role, e = readRole(ctx, tx, req.RoleId)
			if e == nil && res.Role == nil {
				return reject(pb.ErrorCode_PERMISSION_NOT_FOUND, "role not found")
			}
			return e
		})
	}
	if err != nil {
		res.Role = nil
	}
	res.Status = resultStatus(err)
	return res, nil
}

func (s *Server) DeleteRole(ctx context.Context, req *pb.DeleteRoleRequest) (*pb.RoleResponse, error) {
	res := &pb.RoleResponse{}
	var err error
	if req == nil || !roleIDPattern.MatchString(req.RoleId) || req.ExpectedVersion <= 0 {
		err = invalid("role_id and a positive expected_version required")
	} else {
		res.Role, err = s.store.deleteRole(ctx, req)
	}
	res.Status = resultStatus(err)
	return res, nil
}

func (s *Server) ListRoles(ctx context.Context, req *pb.ListRolesRequest) (*pb.ListRolesResponse, error) {
	res := &pb.ListRolesResponse{}
	if req == nil {
		return &pb.ListRolesResponse{Status: resultStatus(invalid("request required"))}, nil
	}
	n, err := pageLimit(req.Limit)
	if err == nil && req.AfterRoleId != "" && !roleIDPattern.MatchString(req.AfterRoleId) {
		err = invalid("invalid after_role_id")
	}
	if err == nil {
		res.Roles, res.NextAfterRoleId, err = s.store.listRoles(ctx, req, n)
	}
	res.Status = resultStatus(err)
	return res, nil
}

func (s *Server) SetSubjectRole(ctx context.Context, req *pb.SetSubjectRoleRequest) (*pb.SubjectResponse, error) {
	res := &pb.SubjectResponse{}
	var err error
	if req == nil || !validKey(req.Key) || req.ExpectedVersion < 0 || (req.RoleId != "" && !roleIDPattern.MatchString(req.RoleId)) {
		err = invalid("invalid key, role_id or expected_version")
	} else {
		res.Subject, err = s.store.setSubjectRole(ctx, req)
	}
	res.Status = resultStatus(err)
	return res, nil
}

func (s *Server) GetSubject(ctx context.Context, req *pb.GetSubjectRequest) (*pb.SubjectResponse, error) {
	res := &pb.SubjectResponse{}
	var err error
	if req == nil || !validKey(req.Key) {
		err = invalid("invalid key")
	} else {
		err = s.store.transaction(ctx, true, func(tx *db.Tx) error {
			var e error
			res.Subject, e = readSubject(ctx, tx, req.Key)
			return e
		})
	}
	if err != nil {
		res.Subject = nil
	}
	res.Status = resultStatus(err)
	return res, nil
}

func (s *Server) ListSubjects(ctx context.Context, req *pb.ListSubjectsRequest) (*pb.ListSubjectsResponse, error) {
	res := &pb.ListSubjectsResponse{}
	if req == nil {
		return &pb.ListSubjectsResponse{Status: resultStatus(invalid("request required"))}, nil
	}
	n, err := pageLimit(req.Limit)
	if err == nil && req.AfterKey != "" && !validKey(req.AfterKey) {
		err = invalid("invalid after_key")
	}
	if err == nil {
		res.Subjects, res.NextAfterKey, err = s.store.listSubjects(ctx, req.AfterKey, n)
	}
	res.Status = resultStatus(err)
	return res, nil
}

func (s *Server) Check(ctx context.Context, req *pb.CheckRequest) (*pb.CheckResponse, error) {
	res := &pb.CheckResponse{}
	var err error
	if req == nil || !validKey(req.Key) || len(req.Permissions) == 0 || len(req.Permissions) > 128 {
		err = invalid("key and 1..128 permissions required")
	} else {
		for _, permission := range req.Permissions {
			if !permissionPattern.MatchString(permission) {
				err = invalid("invalid permission name")
				break
			}
		}
		if err == nil {
			res, err = s.store.check(ctx, req)
		}
	}
	if err != nil {
		res = &pb.CheckResponse{}
	} else if res.AllAllowed {
		s.allowedChecks.Add(1)
	} else {
		s.deniedChecks.Add(1)
	}
	res.Status = resultStatus(err)
	return res, nil
}

func (s *Server) GetNodeStatus(ctx context.Context, req *pb.NodeStatusRequest) (*pb.NodeStatusResponse, error) {
	if !s.ready.Load() {
		return &pb.NodeStatusResponse{Status: resultStatus(nil)}, nil
	}
	err := s.store.transaction(ctx, true, func(tx *db.Tx) error {
		role, err := readRole(ctx, tx, "superadmin")
		if err == nil && (role == nil || role.Deleted) {
			return errors.New("missing built-in superadmin")
		}
		return err
	})
	return &pb.NodeStatusResponse{Status: resultStatus(err), Ready: err == nil && s.ready.Load()}, nil
}
