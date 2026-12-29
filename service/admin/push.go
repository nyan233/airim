package admin

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"regexp"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/service/admin/client/model"
	"github.com/nyan233/airim/service/admin/client/pb"
	syspush "github.com/nyan233/airim/service/syspush/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

const (
	pushRead = "admin.syspush.read"
	pushSend = "admin.syspush.test"
)

var pushRequestID = regexp.MustCompile("^[0-9a-f]{32}$")

type pushAccess struct {
	adminID    int64
	send, logs bool
}

func (s *Server) pushOperator(ctx context.Context, token string, sending bool) (pushAccess, error) {
	account, err := s.operator(ctx, token)
	if err != nil {
		return pushAccess{}, err
	}
	if account.Account == rootAccount {
		return pushAccess{adminID: account.Id, send: true, logs: true}, nil
	}
	// Resolve all capabilities in the same RBAC snapshot, including the
	// optional permission to correlate provider logs on the result page.
	grants, err := s.permissions.Check(ctx, &permissionpb.CheckRequest{
		Key: subjectKey(account.Id), Permissions: []string{usersRead, pushRead, pushSend, logsRead},
	})
	if err != nil {
		return pushAccess{}, err
	}
	return pushGrants(account.Id, grants.GetDecisions(), sending)
}

func pushGrants(id int64, grants []*permissionpb.Decision, sending bool) (pushAccess, error) {
	denied := &rpc.RemoteError{Source: "permission", Code: int32(permissionpb.ErrorCode_PERMISSION_DENIED), Message: "permission denied"}
	var role string
	allowed := make(map[string]bool)
	for _, g := range grants {
		if !g.GetAllowed() {
			continue
		}
		if g.MatchedRoleId == "" || role != "" && g.MatchedRoleId != role {
			return pushAccess{}, denied
		}
		role = g.MatchedRoleId
		allowed[g.Permission] = true
	}
	if !allowed[usersRead] || !allowed[pushRead] || sending && !allowed[pushSend] {
		return pushAccess{}, denied
	}
	return pushAccess{adminID: id, send: allowed[pushSend], logs: allowed[logsRead]}, nil
}

func (s *Server) ListPushTestDevices(ctx context.Context, req *pb.ListPushTestDevicesRequest) (*pb.PushTestDevicesResponse, error) {
	access, err := s.pushOperator(ctx, req.GetSessionToken(), false)
	if err != nil {
		return nil, err
	}
	limit, err := pageLimit(req.GetLimit(), 0)
	if err != nil || req.GetUserId() <= 0 || req.AfterDeviceId != "" && !mqtt.DeviceIDPattern.MatchString(req.AfterDeviceId) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid user or cursor")
	}
	account, err := s.users.AdminGetUser(ctx, &userpb.AdminGetUserRequest{UserId: req.UserId})
	if err != nil {
		return nil, err
	}
	if account.GetUser().GetProfile().GetId() != req.UserId {
		return nil, reject(pb.ErrorCode_ADMIN_NOT_FOUND, "user not found")
	}
	page, err := s.mqtt.ListDevices(ctx, &mqttpb.ListDevicesRequest{
		UserId: req.UserId, AfterDeviceId: req.AfterDeviceId, Limit: limit, Refresh: true,
	})
	if err != nil {
		return nil, err
	}
	out := &pb.PushTestDevicesResponse{CanTest: access.send, NextAfterDeviceId: page.GetNextAfterDeviceId()}
	if len(page.GetDevices()) == 0 {
		return out, nil
	}
	query := &userpb.PushTargetsRequest{}
	for _, d := range page.Devices {
		if d.GetUserId() != req.UserId || !mqtt.DeviceIDPattern.MatchString(d.DeviceId) {
			return nil, reject(pb.ErrorCode_ADMIN_UNAVAILABLE, "inconsistent MQTT device owner")
		}
		query.Candidates = append(query.Candidates, &userpb.PushCandidate{UserId: req.UserId, DeviceId: d.DeviceId})
	}
	info, err := s.users.BatchPushTargets(ctx, query)
	if err != nil {
		return nil, err
	}
	if len(info.GetTargets()) != len(page.Devices) {
		return nil, reject(pb.ErrorCode_ADMIN_UNAVAILABLE, "incomplete device information")
	}
	for i, d := range page.Devices {
		out.Devices = append(out.Devices, pushTestDevice(d, info.Targets[i], account.User.Disabled))
	}
	return out, nil
}

func pushTestDevice(d *mqttpb.Device, target *userpb.PushTarget, disabled bool) *pb.PushTestDevice {
	out := &pb.PushTestDevice{DeviceId: d.DeviceId, Online: d.Online, LastSeenAtMs: d.LastSeenAtMs, Platform: target.GetPlatform()}
	if target != nil {
		out.Permission = target.Permission
	}
	active := !disabled && d.Status == mqttpb.DeviceStatus_DEVICE_ACTIVE && target.GetActive()
	out.FcmAvailable = active && syspush.Enabled() && target.GetBindingRef() != ""
	switch {
	case disabled:
		out.Reason = "用户已禁用"
	case !active:
		out.Reason = "设备已失效或登录已过期"
	case !d.Online && !syspush.Enabled():
		out.Reason = "远程推送未启用"
	case !d.Online && !out.FcmAvailable:
		out.Reason = "设备离线且无可用 FCM 绑定"
	default:
		out.Selectable = true
	}
	return out
}

func (s *Server) SendPushTest(ctx context.Context, req *pb.SendPushTestRequest) (*pb.PushTestResponse, error) {
	access, err := s.pushOperator(ctx, req.GetSessionToken(), true)
	if err != nil {
		return nil, err
	}
	if req.GetUserId() <= 0 || !mqtt.DeviceIDPattern.MatchString(req.DeviceId) || !pushRequestID.MatchString(req.RequestId) || !validReason(req.Reason) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid push test")
	}
	var id [16]byte
	rand.Read(id[:])
	now := time.Now().UnixMilli()
	test := &pb.PushTest{
		UserId: req.UserId, DeviceId: req.DeviceId, RequestId: req.RequestId,
		TestId: hex.EncodeToString(id[:]), TestCode: strings.ToUpper(req.RequestId[:6]),
		CreatedAtMs: now, ExpiresAtMs: now + syspush.Lifetime.Milliseconds(), Stage: "UNKNOWN",
	}
	initial, err := proto.Marshal(test)
	if err != nil {
		return nil, err
	}
	// Unique indexes decide the winner across all admin replicas. A duplicate
	// request always reads the original record, even while it is in flight.
	var rowID int64
	created, err := s.db.ScanRow(ctx, `INSERT INTO admin_push_tests
		(admin_id, request_id, test_id, user_id, device_id, reason, created_at_ms, expires_at_ms, operator_window, device_window, result)
		VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) ON CONFLICT DO NOTHING RETURNING id`,
		[]any{access.adminID, req.RequestId, test.TestId, req.UserId, req.DeviceId, req.Reason,
			now, test.ExpiresAtMs, now / 1000, now / 5000, initial}, &rowID)
	if err != nil {
		return nil, err
	}
	if !created {
		return s.readPushTest(ctx, access, req.RequestId, req)
	}
	audit(ctx, access.adminID, "send_push_test", test.TestId, req.Reason)
	if err = s.dispatchPushTest(ctx, test); err != nil {
		test.Stage = "UNKNOWN"
		test.LastError = rpc.PublicError(ctx, ServiceName, err).Status()
	}
	test.UpdatedAtMs = time.Now().UnixMilli()
	result, err := proto.Marshal(test)
	if err != nil {
		return nil, err
	}
	// A gateway timeout must not erase the outcome of a completed dispatch.
	save, cancel := context.WithTimeout(context.WithoutCancel(ctx), 3*time.Second)
	defer cancel()
	if _, err = s.db.Update(save, &model.PushTest{}, db.Set{"result": result}, eq("id", rowID)); err != nil {
		return nil, err
	}
	return &pb.PushTestResponse{Test: test}, nil
}

func (s *Server) GetPushTest(ctx context.Context, req *pb.GetPushTestRequest) (*pb.PushTestResponse, error) {
	access, err := s.pushOperator(ctx, req.GetSessionToken(), false)
	if err != nil {
		return nil, err
	}
	if !pushRequestID.MatchString(req.GetRequestId()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid request ID")
	}
	return s.readPushTest(ctx, access, req.RequestId, nil)
}

func (s *Server) readPushTest(ctx context.Context, access pushAccess, requestID string, replay *pb.SendPushTestRequest) (*pb.PushTestResponse, error) {
	row, err := db.First[model.PushTest](ctx, s.db, eq("admin_id", access.adminID), eq("request_id", requestID))
	if err != nil {
		return nil, err
	}
	test, err := storedPushTest(row, replay)
	if err != nil {
		return nil, err
	}
	if test.EventId != "" {
		s.refreshPushTest(ctx, test, access.logs)
	}
	return &pb.PushTestResponse{Test: test}, nil
}

func storedPushTest(row *model.PushTest, replay *pb.SendPushTestRequest) (*pb.PushTest, error) {
	switch {
	case row == nil && replay != nil:
		return nil, reject(pb.ErrorCode_ADMIN_PUSH_RATE_LIMITED, "push tests are rate limited")
	case row == nil:
		return nil, reject(pb.ErrorCode_ADMIN_NOT_FOUND, "push test not found")
	case replay != nil && (row.UserId != replay.UserId || row.DeviceId != replay.DeviceId || row.Reason != replay.Reason):
		return nil, reject(pb.ErrorCode_ADMIN_CONFLICT, "request ID already used for another push test")
	}
	test := new(pb.PushTest)
	if err := proto.Unmarshal(row.Result, test); err != nil {
		return nil, err
	}
	return test, nil
}
