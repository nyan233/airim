package admin

import (
	"context"
	"errors"
	"strings"
	"testing"

	"github.com/nyan233/airim/infra/logquery"
	"github.com/nyan233/airim/infra/rpc"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	permissionpb "github.com/nyan233/airim/infra/service/permission/client/pb"
	"github.com/nyan233/airim/service/admin/client/model"
	"github.com/nyan233/airim/service/admin/client/pb"
	syspush "github.com/nyan233/airim/service/syspush/client"
	pushpb "github.com/nyan233/airim/service/syspush/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestPushPermissions(t *testing.T) {
	grant := func(name string) *permissionpb.Decision {
		return &permissionpb.Decision{Permission: name, Allowed: true, MatchedRoleId: "ops"}
	}
	read := []*permissionpb.Decision{grant(usersRead), grant(pushRead)}
	if access, err := pushGrants(7, read, false); err != nil || access.send || access.logs || access.adminID != 7 {
		t.Fatalf("read-only access: %+v, %v", access, err)
	}
	for _, grants := range [][]*permissionpb.Decision{
		read, {grant(pushSend)}, {grant(pushRead), grant(pushSend)}, {grant(usersRead), grant(pushSend)},
		{grant(usersRead), grant(pushRead), {Permission: pushSend, Allowed: true, MatchedRoleId: "other"}},
	} {
		if _, err := pushGrants(7, grants, true); err == nil {
			t.Fatalf("granted send with incomplete or mixed role: %v", grants)
		}
	}
	all := append(read, grant(pushSend), grant(logsRead))
	if access, err := pushGrants(7, all, true); err != nil || !access.send || !access.logs {
		t.Fatalf("full access: %+v, %v", access, err)
	}
}

func TestPushDevices(t *testing.T) {
	t.Setenv("AIRIM_SYSPUSH_ENABLED", "0")
	d := &mqttpb.Device{DeviceId: "device", Online: true, Status: mqttpb.DeviceStatus_DEVICE_ACTIVE}
	target := &userpb.PushTarget{Active: true}
	if got := pushTestDevice(d, target, false); !got.Selectable || got.FcmAvailable || got.Permission != nil {
		t.Fatalf("MQTT should work without a binding: %v", got)
	}
	d.Online = false
	target.BindingRef = "opaque"
	if got := pushTestDevice(d, target, false); got.Selectable || got.Reason == "" {
		t.Fatalf("disabled FCM: %v", got)
	}
	t.Setenv("AIRIM_SYSPUSH_ENABLED", "1")
	if got := pushTestDevice(d, target, false); !got.Selectable || !got.FcmAvailable || strings.Contains(got.String(), target.BindingRef) {
		t.Fatalf("offline enabled: %v", got)
	}
	d.Online = true
	if pushTestDevice(d, target, true).Selectable {
		t.Fatal("disabled account")
	}
	target.Active = false
	if pushTestDevice(d, target, false).Selectable {
		t.Fatal("stale login")
	}
}

func TestPushReplay(t *testing.T) {
	original := &pb.PushTest{RequestId: "123", TestId: "test", Stage: "UNKNOWN", UserId: 1, DeviceId: "a"}
	result, err := proto.Marshal(original)
	if err != nil {
		t.Fatal(err)
	}
	row := &model.PushTest{UserId: 1, DeviceId: "a", Reason: "lock screen", Result: result}
	req := &pb.SendPushTestRequest{RequestId: "123", UserId: 1, DeviceId: "a", Reason: "lock screen"}
	if got, err := storedPushTest(row, req); err != nil || !proto.Equal(got, original) {
		t.Fatalf("in-flight replay: %v %v", got, err)
	}
	check := func(row *model.PushTest, req *pb.SendPushTestRequest, code pb.ErrorCode) {
		t.Helper()
		_, err := storedPushTest(row, req)
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || remote.Source != ServiceName || remote.Code != int32(code) {
			t.Fatalf("got %v, want %v", err, code)
		}
	}
	check(nil, nil, pb.ErrorCode_ADMIN_NOT_FOUND)
	check(nil, req, pb.ErrorCode_ADMIN_PUSH_RATE_LIMITED)
	for _, mutate := range []func(*pb.SendPushTestRequest){
		func(r *pb.SendPushTestRequest) { r.DeviceId = "other" },
		func(r *pb.SendPushTestRequest) { r.UserId++ },
		func(r *pb.SendPushTestRequest) { r.Reason += "!" },
	} {
		changed := proto.CloneOf(req)
		mutate(changed)
		check(row, changed, pb.ErrorCode_ADMIN_CONFLICT)
	}
}

func TestPushRoutes(t *testing.T) {
	t.Setenv("AIRIM_SYSPUSH_ENABLED", "1")
	for _, tc := range []struct {
		name, report, stage string
		wantErr             bool
	}{
		{"only selected device", "online", "MQTT_SCHEDULED", false},
		{"expired login at route check", "", "SKIPPED", false},
		{"wrong device", "other", "SKIPPED", false},
		{"ambiguous publish must not fall back", "error", "UNKNOWN", true},
		{"offline without binding", "no-binding", "SKIPPED", false},
		{"offline bound", "offline", "QUEUED", false},
		{"MQ publish failure", "mq-error", "UNKNOWN", true},
	} {
		t.Run(tc.name, func(t *testing.T) {
			test := &pb.PushTest{UserId: 3, DeviceId: "only", TestId: "opaque", TestCode: "7F2A6C", CreatedAtMs: 123, Stage: "UNKNOWN"}
			binding := strings.Repeat("c", 32)
			var published int
			d := pushDispatch{
				route: func(_ context.Context, h user.Hint) error {
					n := h.Notification
					if h.UserID != 3 || h.OnlyDevice != "only" || n.EventId != "opaque" || string(n.Payload) != "7F2A6C" || n.SchemaVersion != 1 || n.EventType != "syspush.test" {
						t.Fatalf("invalid single-device notification: %+v", h)
					}
					switch tc.report {
					case "online":
						h.Report("only", true)
					case "other":
						h.Report("other", false)
					case "error":
						h.Report("only", false)
						return errors.New("unknown")
					case "offline", "no-binding", "mq-error":
						h.Report("only", false)
					}
					return nil
				},
				targets: func(_ context.Context, req *userpb.PushTargetsRequest) (*userpb.PushTargetsResponse, error) {
					if tc.report != "offline" && tc.report != "no-binding" && tc.report != "mq-error" {
						t.Fatal("unexpected remote lookup")
					}
					if len(req.Candidates) != 1 || req.Candidates[0].UserId != 3 || req.Candidates[0].DeviceId != "only" || req.Candidates[0].CreatedAtMs != 123 {
						t.Fatal(req)
					}
					if tc.report == "no-binding" {
						binding = ""
					}
					return &userpb.PushTargetsResponse{Targets: []*userpb.PushTarget{{Active: true, BindingRef: binding}}}, nil
				},
				publish: func(_ context.Context, req *mqpb.PublishBatchRequest) (*mqpb.PublishBatchResponse, error) {
					published++
					if len(req.Messages) != 1 || req.Messages[0].Topic != syspush.Topic || req.Messages[0].EventType != syspush.Test {
						t.Fatal(req)
					}
					payload := new(pushpb.Push)
					if err := proto.Unmarshal(req.Messages[0].Payload, payload); err != nil || payload.BindingRef != binding || payload.TestCode != "7F2A6C" || payload.ExpiresAtMs != 123+syspush.Lifetime.Milliseconds() {
						t.Fatalf("invalid test payload: %v %v", payload, err)
					}
					result := &mqpb.PublishResponse{Location: &mqpb.Location{Topic: syspush.Topic, Partition: 1, Offset: 7}}
					if tc.report == "mq-error" {
						result.Status = &pb.Status{Source: "mq", Code: 10001, Message: "not found"}
					}
					return &mqpb.PublishBatchResponse{Results: []*mqpb.PublishResponse{result}}, nil
				},
			}
			err := d.send(t.Context(), test)
			if (err != nil) != tc.wantErr || test.Stage != tc.stage {
				t.Fatalf("result %v %v", test, err)
			}
			if tc.report == "mq-error" {
				var remote *rpc.RemoteError
				if !errors.As(err, &remote) || remote.Source != "mq" || remote.Code != 10001 || remote.Message != "not found" {
					t.Fatal(err)
				}
			}
			if tc.report == "offline" || tc.report == "mq-error" {
				if published != 1 || test.Channel != "FCM" || test.EventId == "" || strings.Contains(test.String(), binding) {
					t.Fatalf("missing or unsafe event reference: %v", test)
				}
				if tc.report == "offline" && test.GetLocation().GetOffset() != 7 {
					t.Fatal(test)
				}
			} else if published != 0 {
				t.Fatal("unexpected MQ publish")
			}
		})
	}
}

func TestPushDeliveryAndLogCorrelation(t *testing.T) {
	loc := &mqpb.Location{Topic: syspush.Topic, Partition: 2, Offset: 11}
	test := &pb.PushTest{Location: loc, EventId: "sp-x"}
	d := &mqpb.Delivery{Location: loc, SubscriptionId: syspush.Subscription, EventId: "sp-x",
		Attempts: 2, State: mqpb.DeliveryState_RETRY, NextRetryAtMs: 99, LastError: &pb.Status{Source: "syspush", Code: 10001, Message: "retry"}}
	applyPushDelivery(test, []*mqpb.Delivery{d})
	if test.Stage != "RETRY" || test.NextRetryAtMs != 99 || test.LastError.Source != "syspush" {
		t.Fatal(test)
	}
	d.State = mqpb.DeliveryState_COMPLETED
	applyPushDelivery(test, []*mqpb.Delivery{d})
	if test.Stage != "COMPLETED" || test.FcmRequests != nil {
		t.Fatal(test)
	}
	d.EventId = "other"
	applyPushDelivery(test, []*mqpb.Delivery{d})
	if test.Stage != "UNKNOWN" {
		t.Fatal("unrelated delivery")
	}
	applyPushLogs(test, []logquery.Entry{
		{"service": "syspush", "event_id": "other", "_msg": "FCM send sp-x", "fcm_result": "accepted"},
		{"service": "admin", "event_id": "sp-x", "_msg": "FCM send sp-x", "fcm_result": "accepted"},
		{"service": "syspush", "event_id": "sp-x", "_msg": "FCM send sp-x", "fcm_result": "private provider response"},
	})
	if test.FcmRequests != nil || test.FcmResult != "" {
		t.Fatal("unrelated or unsafe provider information")
	}
	applyPushLogs(test, []logquery.Entry{
		{"service": "syspush", "event_id": "sp-x", "_msg": "FCM send sp-x", "fcm_result": "accepted"},
		{"service": "syspush", "event_id": "sp-x", "_msg": "FCM send sp-x", "fcm_result": "retry"},
	})
	if test.GetFcmRequests() != 2 || test.FcmResult != "accepted" {
		t.Fatal(test)
	}
}
