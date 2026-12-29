//go:build integration

package admin_test

import (
	"bytes"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"regexp"
	"strings"
	"testing"
	"time"

	dbpb "github.com/nyan233/airim/infra/database/pb"
	"github.com/nyan233/airim/infra/rpc"
	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

type response interface{ RPCError() error }

type gateway struct {
	base string
	http *http.Client
}

func endpoint(t *testing.T, env string) gateway {
	t.Helper()
	value := strings.TrimRight(os.Getenv(env), "/")
	if value == "" {
		t.Fatalf("%s must point to a test gateway", env)
	}
	return gateway{base: value, http: &http.Client{Timeout: 12 * time.Second}}
}

func (g gateway) post(t *testing.T, route string, req any, out response) (int, error) {
	t.Helper()
	data, err := jjs.Marshal(req)
	if err != nil {
		return 0, err
	}
	request, err := http.NewRequestWithContext(t.Context(), http.MethodPost, g.base+"/api/"+route, bytes.NewReader(data))
	if err != nil {
		return 0, err
	}
	request.Header.Set("Content-Type", "application/json")
	if session, ok := req.(interface{ GetSessionToken() string }); ok {
		header := "IM_SESSION_ID"
		if strings.HasPrefix(route, "admin/") {
			header = "ADMIN_SESSION_ID"
		}
		request.Header.Set(header, session.GetSessionToken())
	}
	res, err := g.http.Do(request)
	if err != nil {
		return 0, err
	}
	defer res.Body.Close()
	if res.StatusCode == http.StatusUnauthorized {
		var failure struct {
			Status *gatewaypb.Status `json:"status"`
		}
		data, err := io.ReadAll(res.Body)
		if err != nil || jjs.Unmarshal(data, &failure) != nil || failure.Status == nil || failure.Status.RPCError() == nil {
			return res.StatusCode, fmt.Errorf("%s: missing gateway error", route)
		}
		return res.StatusCode, failure.Status.RPCError()
	}
	if res.StatusCode != http.StatusOK {
		return res.StatusCode, fmt.Errorf("%s: HTTP %d (request ID %s)", route, res.StatusCode, res.Header.Get("X-Request-ID"))
	}
	body, err := io.ReadAll(res.Body)
	if err != nil {
		return res.StatusCode, err
	}
	if err := jjs.Unmarshal(body, out); err != nil {
		return res.StatusCode, err
	}
	return res.StatusCode, out.RPCError()
}

func ok(t *testing.T, g gateway, route string, req any, out response) {
	t.Helper()
	if _, err := g.post(t, route, req, out); err != nil {
		t.Fatalf("%s: %v", route, err)
	}
}

func rejected(t *testing.T, g gateway, route string, req any, out response, source string, code int32) {
	t.Helper()
	_, err := g.post(t, route, req, out)
	var remote *rpc.RemoteError
	if !errors.As(err, &remote) || remote.Source != source || remote.Code != code {
		t.Fatalf("%s: got %v, want %s code %d", route, err, source, code)
	}
}

func login(t *testing.T, g gateway, account, password string) *pb.SessionResponse {
	t.Helper()
	session := &pb.SessionResponse{}
	ok(t, g, "admin/Login", &pb.LoginRequest{Account: account, Password: password}, session)
	if !strings.HasPrefix(session.SessionToken, "adm_") || session.GetAccount().GetId() <= 0 {
		t.Fatal("admin did not return an independent session")
	}
	return session
}

func changePassword(t *testing.T, g gateway, token, old, new string) *pb.SessionResponse {
	t.Helper()
	session := &pb.SessionResponse{}
	ok(t, g, "admin/ChangePassword", &pb.ChangePasswordRequest{SessionToken: token, CurrentPassword: old, NewPassword: new}, session)
	if session.SessionToken == "" || session.SessionToken == token || session.GetAccount().GetMustChangePassword() {
		t.Fatal("password change did not rotate session")
	}
	return session
}

func TestComposeAdminWeb(t *testing.T) {
	admin := endpoint(t, "AIRIM_TEST_ADMIN_URL")
	business := endpoint(t, "AIRIM_TEST_GATEWAY_URL")
	get := func(g gateway, path string, wantStatus int, wantContentType string) []byte {
		t.Helper()
		address := g.base + path
		req, err := http.NewRequestWithContext(t.Context(), http.MethodGet, address, nil)
		if err != nil {
			t.Fatal(err)
		}
		res, err := g.http.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		defer res.Body.Close()
		if res.StatusCode != wantStatus {
			t.Fatalf("%s: HTTP %d, want %d", address, res.StatusCode, wantStatus)
		}
		if contentType := res.Header.Get("Content-Type"); wantContentType != "" && !strings.HasPrefix(contentType, wantContentType) {
			t.Fatalf("%s: Content-Type %q, want %s", address, contentType, wantContentType)
		}
		body, err := io.ReadAll(res.Body)
		if err != nil {
			t.Fatal(err)
		}
		return body
	}

	index := get(admin, "/static/adminweb/", http.StatusOK, "text/html")
	get(business, "/static/adminweb/", http.StatusNotFound, "")
	assets := regexp.MustCompile(`(?:src|href)="(/static/adminweb/assets/[^"]+\.(js|css))"`).FindAllSubmatch(index, -1)
	kinds := map[string]string{"js": "text/javascript", "css": "text/css"}
	seen := make(map[string]bool, len(kinds))
	for _, asset := range assets {
		kind := string(asset[2])
		path := string(asset[1])
		get(admin, path, http.StatusOK, kinds[kind])
		get(business, path, http.StatusNotFound, "")
		seen[kind] = true
	}
	if len(seen) != len(kinds) {
		t.Fatal("admin index did not include both built JS and CSS assets")
	}
}

// Exercise the persistent request claim without registering a target or
// dispatching to a real client in the integration environment.
func checkPushTests(t *testing.T, admin gateway, root, reader string, uid int64) {
	t.Helper()
	devices := &pb.PushTestDevicesResponse{}
	ok(t, admin, "admin/ListPushTestDevices", &pb.ListPushTestDevicesRequest{SessionToken: reader, UserId: uid}, devices)
	if devices.CanTest {
		t.Fatal("read-only user can send test pushes")
	}
	send := &pb.SendPushTestRequest{
		SessionToken: reader, UserId: uid, DeviceId: "d_" + strings.Repeat("0", 32),
		RequestId: "7f2a6c" + strings.Repeat("1", 26), Reason: "exercise skipped device",
	}
	rejected(t, admin, "admin/SendPushTest", send, &pb.PushTestResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	send.SessionToken = root
	first := &pb.PushTestResponse{}
	ok(t, admin, "admin/SendPushTest", send, first)
	if first.GetTest().GetStage() != "SKIPPED" || first.Test.TestCode != "7F2A6C" || first.Test.TestId == "" {
		t.Fatal("unregistered target was not skipped")
	}
	replay := &pb.PushTestResponse{}
	ok(t, admin, "admin/SendPushTest", send, replay)
	if replay.GetTest().GetTestId() != first.Test.TestId {
		t.Fatal("request replay created another test")
	}
	send.Reason = "different purpose"
	rejected(t, admin, "admin/SendPushTest", send, &pb.PushTestResponse{}, "admin", int32(pb.ErrorCode_ADMIN_CONFLICT))
	get := &pb.GetPushTestRequest{SessionToken: reader, RequestId: send.RequestId}
	rejected(t, admin, "admin/GetPushTest", get, &pb.PushTestResponse{}, "admin", int32(pb.ErrorCode_ADMIN_NOT_FOUND))
	get.SessionToken = root
	record := &pb.PushTestResponse{}
	ok(t, admin, "admin/GetPushTest", get, record)
	if record.GetTest().GetTestId() != first.Test.TestId || record.Test.Detail == "" {
		t.Fatal("missing stored test result")
	}
}

func TestComposeAdminManagement(t *testing.T) {
	admin := endpoint(t, "AIRIM_TEST_ADMIN_URL")
	business := endpoint(t, "AIRIM_TEST_GATEWAY_URL")
	initial := &pb.LoginRequest{Account: "root", Password: "123456"}
	bootstrap := login(t, business, "root", "123456")
	if !bootstrap.GetAccount().GetRoot() || !bootstrap.GetAccount().GetMustChangePassword() {
		t.Fatal("root must change the bootstrap password")
	}
	rejected(t, admin, "admin/ListUsers", &pb.ListUsersRequest{SessionToken: bootstrap.SessionToken}, &pb.UsersResponse{}, "admin", int32(pb.ErrorCode_ADMIN_PASSWORD_CHANGE_REQUIRED))
	rejected(t, admin, "admin/ExecuteSQL", &pb.ExecuteSQLRequest{SessionToken: bootstrap.SessionToken, Sql: "SHOW TABLES"}, &pb.ExecuteSQLResponse{}, "admin", int32(pb.ErrorCode_ADMIN_PASSWORD_CHANGE_REQUIRED))
	rejected(t, admin, "admin/GenerateInvitationCodes", &pb.GenerateInvitationCodesRequest{SessionToken: bootstrap.SessionToken, Count: 1, Reason: "before changing password"}, &pb.InvitationCodesResponse{}, "admin", int32(pb.ErrorCode_ADMIN_PASSWORD_CHANGE_REQUIRED))
	root := changePassword(t, admin, bootstrap.SessionToken, "123456", "ci-root-replacement-password")
	rootToken := root.SessionToken
	sql := &pb.ExecuteSQLRequest{SessionToken: rootToken, Sql: "SHOW TABLES"}
	tables := &pb.ExecuteSQLResponse{}
	ok(t, admin, "admin/ExecuteSQL", sql, tables)
	if tables.Database == "" || len(tables.Columns) != 1 || len(tables.Rows) == 0 {
		t.Fatal("SQL console did not return the database catalog")
	}
	if status, _ := business.post(t, "database/Raw", &pb.ExecuteSQLRequest{Sql: "SHOW TABLES"}, &pb.ExecuteSQLResponse{}); status != http.StatusNotFound {
		t.Fatalf("public gateway database.Raw returned HTTP %d", status)
	}
	sql.Sql = "SELECT * FROM nonexistent_sql_console_table"
	rejected(t, admin, "admin/ExecuteSQL", sql, &pb.ExecuteSQLResponse{}, "database", int32(dbpb.Failure_SQL_ERROR))
	sql.Sql, sql.Write = "CREATE TABLE console_test (id INTEGER PRIMARY KEY)", true
	rejected(t, admin, "admin/ExecuteSQL", sql, &pb.ExecuteSQLResponse{}, "admin", int32(pb.ErrorCode_ADMIN_INVALID_ARGUMENT))
	sql.Reason = "test SQL console"
	ok(t, admin, "admin/ExecuteSQL", sql, &pb.ExecuteSQLResponse{})
	sql.Sql = "INSERT INTO console_test (id) VALUES (9007199254740993)"
	changed := &pb.ExecuteSQLResponse{}
	ok(t, admin, "admin/ExecuteSQL", sql, changed)
	if changed.RowsAffected != "1" {
		t.Fatalf("affected rows: %q", changed.RowsAffected)
	}
	sql.Sql, sql.Write = "SELECT id FROM console_test", false
	rows := &pb.ExecuteSQLResponse{}
	ok(t, admin, "admin/ExecuteSQL", sql, rows)
	if len(rows.Rows) != 1 || len(rows.Rows[0].Cells) != 1 || rows.Rows[0].Cells[0].Value != "9007199254740993" {
		t.Fatal("SQL result lost integer precision")
	}
	sql.Sql, sql.Write = "DROP TABLE console_test", true
	ok(t, admin, "admin/ExecuteSQL", sql, &pb.ExecuteSQLResponse{})
	// The same valid admin token must not authenticate from an IM header or body.
	for _, header := range []string{"", "IM_SESSION_ID", "ADMIN_SESSION_ID"} {
		body, err := jjs.Marshal(&pb.SessionRequest{SessionToken: rootToken})
		if err != nil {
			t.Fatal(err)
		}
		request, err := http.NewRequestWithContext(t.Context(), http.MethodPost, business.base+"/api/admin/Me", bytes.NewReader(body))
		if err != nil {
			t.Fatal(err)
		}
		request.Header.Set("Content-Type", "application/json")
		if header != "" {
			request.Header.Set(header, rootToken)
		}
		res, err := business.http.Do(request)
		if err != nil {
			t.Fatal(err)
		}
		data, err := io.ReadAll(res.Body)
		res.Body.Close()
		if err != nil {
			t.Fatal(err)
		}
		var account pb.AccountResponse
		if err := jjs.Unmarshal(data, &account); err != nil {
			t.Fatal(err)
		}
		if header == "ADMIN_SESSION_ID" {
			if res.StatusCode != 200 || account.RPCError() != nil || account.GetAccount().GetId() != root.Account.Id {
				t.Fatalf("admin header rejected: %s", data)
			}
		} else {
			var remote *rpc.RemoteError
			if !errors.As(account.RPCError(), &remote) || res.StatusCode != http.StatusUnauthorized || remote.Source != "gateway" || remote.Code != int32(gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED) {
				t.Fatalf("wrong credential source accepted: %s", data)
			}
		}
	}
	im := &userpb.AuthResponse{}
	const imPassword = "independent-im-password"
	invitations := &pb.InvitationCodesResponse{}
	ok(t, admin, "admin/GenerateInvitationCodes", &pb.GenerateInvitationCodesRequest{
		SessionToken: rootToken, Count: 2, Reason: "integration test registrations",
	}, invitations)
	if len(invitations.GetInvitations()) != 2 || invitations.Invitations[0].GetCreatedByAdminId() != root.Account.Id {
		t.Fatal("generation did not record the authenticated administrator")
	}
	code := invitations.Invitations[0].GetCode()
	disableCode := &pb.DisableInvitationCodeRequest{SessionToken: rootToken, Code: invitations.Invitations[1].GetCode(), Reason: "test revocation"}
	if status, _ := business.post(t, "user/AdminGenerateInvitationCodes", &userpb.AdminGenerateInvitationCodesRequest{Count: 1, CreatedByAdminId: root.Account.Id}, &userpb.InvitationCodesResponse{}); status != http.StatusNotFound {
		t.Fatalf("public gateway internal invitation generation returned HTTP %d", status)
	}
	rejected(t, business, "user/Register", &userpb.RegisterRequest{Account: "root", Password: imPassword}, &userpb.AuthResponse{}, "user", int32(userpb.ErrorCode_USER_INVITATION_CODE_INVALID))
	ok(t, admin, "admin/DisableInvitationCode", disableCode, &pb.InvitationCodeResponse{})
	rejected(t, business, "user/Register", &userpb.RegisterRequest{
		Account: "root", Password: imPassword, InvitationCode: disableCode.Code,
	}, &userpb.AuthResponse{}, "user", int32(userpb.ErrorCode_USER_INVITATION_CODE_DISABLED))
	ok(t, business, "user/Register", &userpb.RegisterRequest{
		Account: "root", Password: imPassword, DeviceInstanceId: "ci-admin-im-root", InvitationCode: code,
	}, im)
	rejected(t, admin, "admin/Login", &pb.LoginRequest{Account: "root", Password: imPassword}, &pb.SessionResponse{}, "admin", int32(pb.ErrorCode_ADMIN_UNAUTHENTICATED))
	rejected(t, business, "admin/ListUsers", &pb.ListUsersRequest{SessionToken: im.SessionToken}, &pb.UsersResponse{}, "gateway", int32(gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED))

	rejected(t, business, "user/Register", &userpb.RegisterRequest{
		Account: "ci_invitation_reuse", Password: imPassword, InvitationCode: code,
	}, &userpb.AuthResponse{}, "user", int32(userpb.ErrorCode_USER_INVITATION_CODE_USED))
	rejected(t, admin, "admin/DisableInvitationCode", &pb.DisableInvitationCodeRequest{
		SessionToken: rootToken, Code: code, Reason: "attempt to revoke a used invitation",
	}, &pb.InvitationCodeResponse{}, "user", int32(userpb.ErrorCode_USER_INVITATION_CODE_USED))
	rejected(t, admin, "admin/Login", initial, &pb.SessionResponse{}, "admin", int32(pb.ErrorCode_ADMIN_UNAUTHENTICATED))
	rejected(t, admin, "admin/Me", &pb.SessionRequest{SessionToken: bootstrap.SessionToken}, &pb.AccountResponse{}, "gateway", int32(gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED))
	rejected(t, business, "user/GetMyProfile", &userpb.GetMyProfileRequest{SessionToken: rootToken}, &userpb.MyProfileResponse{}, "gateway", int32(gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED))

	staff := &pb.AccountResponse{}
	const tempPassword = "ci-staff-temporary-password"
	ok(t, admin, "admin/CreateAccount", &pb.CreateAccountRequest{SessionToken: rootToken, Account: "ci_staff", Password: tempPassword}, staff)
	staffID := staff.GetAccount().GetId()
	if staffID == root.Account.Id || staffID <= 0 {
		t.Fatal("staff account was not created")
	}
	staffSession := login(t, admin, "ci_staff", tempPassword)
	staffToken := changePassword(t, admin, staffSession.SessionToken, tempPassword, "ci-staff-replacement-password").SessionToken
	listUsers := &pb.ListUsersRequest{SessionToken: staffToken, Account: "root"}
	rejected(t, admin, "admin/ListUsers", listUsers, &pb.UsersResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))

	listInvitations := &pb.ListInvitationCodesRequest{SessionToken: staffToken, State: "used", Code: code}
	rejected(t, admin, "admin/ListInvitationCodes", listInvitations, &pb.InvitationCodesResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))

	role := &pb.PutRoleRequest{SessionToken: rootToken, Reason: "integration test role",
		Role: &permissionpb.PutRoleRequest{RoleId: "ci_readonly", Name: "CI Reader", Permissions: []string{"admin.users.read", "admin.infra.read", "admin.invitations.read", "admin.cronjob.read", "admin.syspush.read"}},
	}
	assigned := &pb.RoleResponse{}
	ok(t, admin, "admin/PutRole", role, assigned)
	rejected(t, admin, "admin/PutRole", role, &pb.RoleResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_VERSION_CONFLICT))
	rejected(t, admin, "admin/PutRole", &pb.PutRoleRequest{SessionToken: staffToken, Role: role.Role, Reason: role.Reason}, &pb.RoleResponse{}, "admin", int32(pb.ErrorCode_ADMIN_FORBIDDEN))
	binding := &pb.AccountRoleResponse{}
	ok(t, admin, "admin/SetAccountRole", &pb.SetAccountRoleRequest{SessionToken: rootToken, AccountId: staffID, RoleId: role.Role.RoleId, Reason: "allow queries"}, binding)
	checkCronJobs(t, admin, root, staffToken)
	checkPushTests(t, admin, rootToken, staffToken, im.GetProfile().GetId())
	users := &pb.UsersResponse{}
	ok(t, admin, "admin/ListUsers", listUsers, users)
	rejected(t, admin, "admin/ExecuteSQL", &pb.ExecuteSQLRequest{SessionToken: staffToken, Sql: "SHOW TABLES"}, &pb.ExecuteSQLResponse{}, "admin", int32(pb.ErrorCode_ADMIN_FORBIDDEN))
	if len(users.Users) != 1 || users.Users[0].GetProfile().GetId() != im.GetProfile().GetId() {
		t.Fatal("staff query did not return the IM user")
	}

	used := &pb.InvitationCodesResponse{}
	ok(t, admin, "admin/ListInvitationCodes", listInvitations, used)
	if len(used.GetInvitations()) != 1 || used.Invitations[0].GetUsedByUserId() != im.Profile.Id {
		t.Fatal("staff query did not return the consumed invitation")
	}
	rejected(t, admin, "admin/GenerateInvitationCodes", &pb.GenerateInvitationCodesRequest{
		SessionToken: staffToken, Count: 1, Reason: "read-only role",
	}, &pb.InvitationCodesResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	rejected(t, admin, "admin/DisableInvitationCode", &pb.DisableInvitationCodeRequest{
		SessionToken: staffToken, Code: disableCode.Code, Reason: "read-only role",
	}, &pb.InvitationCodeResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))

	userID := im.Profile.Id
	disable := &pb.UpdateUserRequest{SessionToken: staffToken, UserId: userID, Disabled: proto.Bool(true), Reason: "test suspension"}
	rejected(t, admin, "admin/UpdateUser", disable, &pb.UserResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	disable.SessionToken = rootToken
	disabled := &pb.UserResponse{}
	ok(t, admin, "admin/UpdateUser", disable, disabled)
	if !disabled.GetUser().GetDisabled() {
		t.Fatal("IM account was not disabled")
	}
	rejected(t, business, "user/GetMyProfile", &userpb.GetMyProfileRequest{SessionToken: im.SessionToken}, &userpb.MyProfileResponse{}, "gateway", int32(gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED))
	rejected(t, business, "user/Login", &userpb.LoginRequest{Account: "root", Password: imPassword}, &userpb.AuthResponse{}, "user", int32(userpb.ErrorCode_USER_ACCOUNT_DISABLED))
	disable.Disabled = proto.Bool(false)
	ok(t, admin, "admin/UpdateUser", disable, &pb.UserResponse{})
	rejected(t, business, "user/GetMyProfile", &userpb.GetMyProfileRequest{SessionToken: im.SessionToken}, &userpb.MyProfileResponse{}, "gateway", int32(gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED))
	ok(t, business, "user/Login", &userpb.LoginRequest{Account: "root", Password: imPassword}, &userpb.AuthResponse{})

	nodes := &pb.NodesResponse{}
	for _, method := range []string{"admin/GetMonitorAccess", "admin/GrafanaAuth"} {
		if code, _ := admin.post(t, method, &pb.SessionRequest{SessionToken: rootToken}, &pb.EmptyResponse{}); code != http.StatusNotFound {
			t.Fatalf("monitoring RPC exposed at JSON route %s: %d", method, code)
		}
	}
	trace := &pb.TraceRequest{SessionToken: staffToken, RequestId: "bad id"}
	recent := &pb.ListRequestTracesRequest{SessionToken: staffToken, Limit: 101}
	logs := &pb.QueryLogsRequest{SessionToken: staffToken, StartTime: "invalid"}
	rejected(t, admin, "admin/ListRequestTraces", recent, &pb.ListRequestTracesResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	rejected(t, admin, "admin/QueryRequestTrace", trace, &pb.TraceResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	rejected(t, admin, "admin/QueryLogs", logs, &pb.QueryLogsResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	ok(t, admin, "admin/DiscoverService", &pb.DiscoverServiceRequest{SessionToken: staffToken, Service: "user"}, nodes)
	if len(nodes.Nodes) == 0 {
		t.Fatal("discovery did not return the user node")
	}
	metrics := &pb.NodeMetricsResponse{}
	ok(t, admin, "admin/GetNodeMetrics", &pb.NodeMetricsRequest{
		SessionToken: staffToken, Service: "user", NodeId: nodes.Nodes[0].NodeId,
	}, metrics)
	if !strings.Contains(metrics.PrometheusText, "user_sessions_issued_total") {
		t.Fatal("discovered user node did not return its expected metric")
	}
	devices := &pb.MQTTDevicesResponse{}
	ok(t, admin, "admin/ListMQTTDevices", &pb.MQTTDevicesRequest{SessionToken: staffToken,
		Options: &mqttpb.ListDevicesRequest{UserId: userID}}, devices)
	if len(devices.Devices) != 1 || devices.Devices[0].DeviceId != im.DeviceId {
		t.Fatal("MQTT returned the wrong user device")
	}
	topics := &pb.MQResponse{}
	ok(t, admin, "admin/ListMQTopics", &pb.MQRequest{SessionToken: staffToken}, topics)
	if len(topics.GetResult().GetTopics()) == 0 {
		t.Fatal("MQ returned no topics")
	}
	config := &pb.PutServiceConfigRequest{SessionToken: rootToken, Service: "user", Name: "ci-admin-config",
		Json: `{"enabled":true}`, ExpectedVersion: proto.Uint64(0), Reason: "test CAS"}
	created := &pb.ServiceConfigResponse{}
	ok(t, admin, "admin/PutServiceConfig", config, created)
	if created.Version != 1 {
		t.Fatal("config did not receive its first version")
	}
	rejected(t, admin, "admin/PutServiceConfig", config, &pb.ServiceConfigResponse{}, "admin", int32(pb.ErrorCode_ADMIN_CONFLICT))
	current := &pb.ServiceConfigResponse{}
	ok(t, admin, "admin/GetServiceConfig", &pb.GetServiceConfigRequest{SessionToken: rootToken, Service: config.Service, Name: config.Name}, current)
	if current.Json != config.Json || current.Version != created.Version {
		t.Fatal("config read did not return saved document and version")
	}

	routes := &pb.GatewayRoutesResponse{}
	listRoutes := &pb.ListGatewayRoutesRequest{SessionToken: staffToken, Service: "message", Method: "Send"}
	rejected(t, admin, "admin/ListGatewayRoutes", listRoutes, &pb.GatewayRoutesResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	listRoutes.SessionToken = rootToken
	ok(t, admin, "admin/ListGatewayRoutes", listRoutes, routes)
	if len(routes.GetRoutes()) != 1 || routes.GetRoutes()[0].GetRoute() != "message/Send" {
		t.Fatalf("expected only message/Send, got %v", routes.GetRoutes())
	}
	send := routes.GetRoutes()[0]
	if send.GetDefaultLimit().GetRatePerSecond() != 500 || send.GetDefaultLimit().GetBurst() != 500 {
		t.Fatalf("message/Send default limit = %v", send.GetDefaultLimit())
	}
	update := &pb.UpdateGatewayRateLimitRequest{
		SessionToken: staffToken,
		Route:        send.GetRoute(),
		Limit:        &gatewaypb.RateLimit{RatePerSecond: 620, Burst: 650},
		Version:      proto.Uint64(send.GetVersion()),
		Reason:       "test gateway rate limit",
	}
	rejected(t, admin, "admin/UpdateGatewayRateLimit", update, &pb.GatewayRateLimitResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	update.SessionToken = rootToken
	saved := &pb.GatewayRateLimitResponse{}
	ok(t, admin, "admin/UpdateGatewayRateLimit", update, saved)
	rejected(t, admin, "admin/UpdateGatewayRateLimit", update, &pb.GatewayRateLimitResponse{}, "gateway", int32(gatewaypb.ErrorCode_GATEWAY_CONFLICT))
	observed := &pb.GatewayRateLimitResponse{}
	ok(t, business, "admin/GetGatewayRateLimit", &pb.GetGatewayRateLimitRequest{SessionToken: rootToken, Route: send.GetRoute()}, observed)
	reset := &pb.GatewayRateLimitResponse{}
	ok(t, admin, "admin/ResetGatewayRateLimit", &pb.ResetGatewayRateLimitRequest{
		SessionToken: rootToken, Route: send.GetRoute(), Version: proto.Uint64(saved.GetRoute().GetVersion()), Reason: "restore gateway rate limit",
	}, reset)
	if !observed.GetRoute().GetOverridden() || !proto.Equal(observed.GetRoute().GetEffectiveLimit(), update.Limit) {
		t.Fatalf("business gateway read returned %v", observed.GetRoute())
	}
	if reset.GetRoute().GetOverridden() || !proto.Equal(reset.GetRoute().GetEffectiveLimit(), send.GetDefaultLimit()) {
		t.Fatalf("reset did not restore default limits: %v", reset.GetRoute())
	}

	// Change the role without issuing a new session. Optional monitoring
	// permissions must never grant access without the base permission.
	role.Role.ExpectedVersion = assigned.Role.Version
	role.Role.Permissions = []string{"admin.infra.read", "admin.monitor.edit", "admin.infra.traces.read"}
	ok(t, admin, "admin/PutRole", role, assigned)
	rejected(t, admin, "admin/QueryRequestTrace", trace, &pb.TraceResponse{}, "admin", int32(pb.ErrorCode_ADMIN_INVALID_ARGUMENT))
	rejected(t, admin, "admin/ListRequestTraces", recent, &pb.ListRequestTracesResponse{}, "admin", int32(pb.ErrorCode_ADMIN_INVALID_ARGUMENT))
	rejected(t, admin, "admin/QueryLogs", logs, &pb.QueryLogsResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	role.Role.ExpectedVersion = assigned.Role.Version
	role.Role.Permissions = []string{"admin.users.read", "admin.monitor.admin", "admin.infra.logs.read"}
	ok(t, admin, "admin/PutRole", role, assigned)
	rejected(t, admin, "admin/ListPushTestDevices", &pb.ListPushTestDevicesRequest{SessionToken: staffToken, UserId: im.Profile.Id}, &pb.PushTestDevicesResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	rejected(t, admin, "admin/QueryRequestTrace", trace, &pb.TraceResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	rejected(t, admin, "admin/QueryLogs", logs, &pb.QueryLogsResponse{}, "admin", int32(pb.ErrorCode_ADMIN_INVALID_ARGUMENT))
	rejected(t, admin, "admin/ListRequestTraces", recent, &pb.ListRequestTracesResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	ok(t, admin, "admin/ListUsers", listUsers, &pb.UsersResponse{})

	ok(t, admin, "admin/SetAccountRole", &pb.SetAccountRoleRequest{SessionToken: rootToken, AccountId: staffID,
		ExpectedVersion: binding.Version, Reason: "revoke read access"}, &pb.AccountRoleResponse{})
	rejected(t, admin, "admin/ListUsers", listUsers, &pb.UsersResponse{}, "permission", int32(permissionpb.ErrorCode_PERMISSION_DENIED))
	rejected(t, admin, "admin/SetAccountDisabled", &pb.SetAccountDisabledRequest{SessionToken: rootToken,
		AccountId: root.Account.Id, Disabled: true, Reason: "root protection test"}, &pb.AccountResponse{}, "admin", int32(pb.ErrorCode_ADMIN_FORBIDDEN))
	ok(t, admin, "admin/SetAccountDisabled", &pb.SetAccountDisabledRequest{SessionToken: rootToken,
		AccountId: staffID, Disabled: true, Reason: "disable test account"}, &pb.AccountResponse{})
	rejected(t, admin, "admin/Me", &pb.SessionRequest{SessionToken: staffToken}, &pb.AccountResponse{}, "gateway", int32(gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED))
}
