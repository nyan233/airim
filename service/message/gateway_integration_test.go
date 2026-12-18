//go:build integration

package message_test

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	mqtt "github.com/eclipse/paho.mqtt.golang"
	"github.com/nyan233/airim/infra/rpc"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

type gateway struct {
	base string
	http *http.Client
}

const testPassword = "compose-test-password"

// All Compose tests in this package share one single-use invitation pool.
var invitationSequence atomic.Uint32

func composeGateway(t *testing.T) *gateway {
	t.Helper()
	base := strings.TrimRight(os.Getenv("AIRIM_TEST_GATEWAY_URL"), "/")
	if base == "" {
		t.Fatal("AIRIM_TEST_GATEWAY_URL must point to the integration test gateway")
	}
	return &gateway{base: base, http: &http.Client{Timeout: 12 * time.Second}}
}

type apiResponse interface {
	RPCError() error
}

func (g *gateway) post(ctx context.Context, route string, input any, reply apiResponse) error {
	data, err := jjs.Marshal(input)
	if err != nil {
		return err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, g.base+"/api/"+route, bytes.NewReader(data))
	if err != nil {
		return err
	}
	req.Header.Set("Content-Type", "application/json")
	if session, ok := input.(interface{ GetSessionToken() string }); ok {
		header := "IM_SESSION_ID"
		if strings.HasPrefix(route, "admin/") {
			header = "ADMIN_SESSION_ID"
		}
		req.Header.Set(header, session.GetSessionToken())
	}
	res, err := g.http.Do(req)
	if err != nil {
		return err
	}
	defer res.Body.Close()
	if res.StatusCode != http.StatusOK {
		return fmt.Errorf("HTTP %d (request ID %s)", res.StatusCode, res.Header.Get("X-Request-ID"))
	}
	data, err = io.ReadAll(res.Body)
	if err != nil {
		return err
	}
	if err := jjs.Unmarshal(data, reply); err != nil {
		return err
	}
	return reply.RPCError()
}

func issue(t *testing.T, g *gateway, route string, input any, reply apiResponse) {
	t.Helper()
	if err := g.post(t.Context(), route, input, reply); err != nil {
		t.Fatalf("%s: %v", route, err)
	}
}

func reject(t *testing.T, g *gateway, route string, input any, reply apiResponse, source string, code int32) {
	t.Helper()
	err := g.post(t.Context(), route, input, reply)
	var status *rpc.RemoteError
	if !errors.As(err, &status) || status.Source != source || status.Code != code {
		t.Fatalf("%s: got %v, want %s code %d", route, err, source, code)
	}
}

func register(t *testing.T, g *gateway, account, instance string) *userpb.AuthResponse {
	t.Helper()
	codes := strings.Split(os.Getenv("AIRIM_TEST_INVITATION_CODES"), ",")
	index := invitationSequence.Add(1) - 1
	if int(index) >= len(codes) || strings.TrimSpace(codes[index]) == "" {
		t.Fatal("AIRIM_TEST_INVITATION_CODES must contain a fresh admin-generated invitation for each test account")
	}
	invitation := strings.TrimSpace(codes[index])
	res := &userpb.AuthResponse{}
	issue(t, g, "user/Register", &userpb.RegisterRequest{
		Account: account, Password: testPassword, DeviceInstanceId: instance,
		InvitationCode: invitation,
	}, res)
	if res.GetSessionToken() == "" || res.GetProfile().GetId() <= 0 ||
		res.GetDeviceId() == "" || res.GetDeviceKey() == "" || res.GetMqttUrl() == "" || res.GetMqttTopic() == "" {
		t.Fatal("register did not return an account, session and MQTT device credentials")
	}
	return res
}

func loginDevice(t *testing.T, g *gateway, account, instance string) *userpb.AuthResponse {
	t.Helper()
	res := &userpb.AuthResponse{}
	issue(t, g, "user/Login", &userpb.LoginRequest{Account: account, Password: testPassword, DeviceInstanceId: instance}, res)
	if res.GetSessionToken() == "" || res.GetDeviceId() == "" {
		t.Fatal("login did not return a device-bound session")
	}
	return res
}

func becomeContacts(t *testing.T, g *gateway, sender, recipient *userpb.AuthResponse) {
	t.Helper()
	res := &contactpb.ContactResponse{}
	issue(t, g, "contact/Apply", &contactpb.ApplyRequest{
		SessionToken: sender.SessionToken, ContactId: recipient.Profile.Id, RequestId: fmt.Sprintf("apply-%d", recipient.Profile.Id),
	}, res)
	if res.GetContact().GetApplicationVersion() <= 0 {
		t.Fatal("contact application has no version")
	}
	issue(t, g, "contact/Respond", &contactpb.RespondRequest{
		SessionToken: recipient.SessionToken, PeerId: sender.Profile.Id,
		ApplicationVersion: res.Contact.ApplicationVersion, Accept: true,
	}, &contactpb.ContactResponse{})
}

func subscribe(t *testing.T, auth *userpb.AuthResponse) <-chan []byte {
	t.Helper()
	password, err := mqttclient.NewConnectPassword(auth.DeviceId, auth.DeviceKey, time.Now())
	if err != nil {
		t.Fatal(err)
	}
	opts := mqtt.NewClientOptions().AddBroker(auth.MqttUrl).
		SetClientID(auth.DeviceId).SetUsername(auth.DeviceId).SetPassword(password).
		SetAutoReconnect(false).SetConnectTimeout(8 * time.Second)
	client := mqtt.NewClient(opts)
	t.Cleanup(func() { client.Disconnect(100) })
	if token := client.Connect(); !token.WaitTimeout(10*time.Second) || token.Error() != nil {
		t.Fatalf("MQTT CONNECT failed: %v", token.Error())
	}
	events := make(chan []byte, 32)
	token := client.Subscribe(auth.MqttTopic, 1, func(_ mqtt.Client, message mqtt.Message) {
		select {
		case events <- bytes.Clone(message.Payload()):
		default:
		}
	})
	if !token.WaitTimeout(10*time.Second) || token.Error() != nil {
		t.Fatalf("MQTT SUBSCRIBE failed: %v", token.Error())
	}
	return events
}

func expectNewMessage(t *testing.T, events <-chan []byte, peer int64, groupID string, msgID int64) {
	t.Helper()
	expectMessageHint(t, events, "message.new", peer, groupID, msgID)
}

func expectMessageHint(t *testing.T, events <-chan []byte, kind string, peer int64, groupID string, msgID int64) {
	t.Helper()
	timeout := time.NewTimer(12 * time.Second)
	defer timeout.Stop()
	for {
		select {
		case <-timeout.C:
			t.Fatalf("timed out waiting for MQTT %s notification", kind)
		case raw := <-events:
			var notification mqttpb.Notification
			if err := proto.Unmarshal(raw, &notification); err != nil {
				t.Fatalf("invalid MQTT notification: %v", err)
			}
			if notification.EventType != kind {
				continue
			}
			var hint pb.NotificationHint
			if err := proto.Unmarshal(notification.Payload, &hint); err != nil {
				t.Fatalf("invalid MQTT message hint: %v", err)
			}
			if hint.PeerId == peer && hint.GroupId == groupID && hint.MsgId == msgID && notification.EventId != "" {
				return
			}
		}
	}
}

func textBody(text string) *pb.MessageContent {
	return &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: text}}}
}

func TestComposePrivateChat(t *testing.T) {
	g := composeGateway(t)
	alice := register(t, g, "ci_private_alice", "ci-private-alice")
	bob := register(t, g, "ci_private_bob", "ci-private-bob-phone")
	aliceDesktop := loginDevice(t, g, "ci_private_alice", "ci-private-alice-desktop")
	aliceEvents := subscribe(t, alice)
	desktopEvents := subscribe(t, aliceDesktop)
	phoneEvents := subscribe(t, bob)
	send := &pb.SendRequest{SessionToken: alice.SessionToken, PeerId: bob.Profile.Id, ClientMsgId: "one-send",
		Kind: pb.Kind_KIND_TEXT, Content: textBody("hello from Alice")}
	reject(t, g, "message/Send", send, &pb.MessageResponse{}, "message", int32(pb.ErrorCode_MESSAGE_FORBIDDEN))
	becomeContacts(t, g, alice, bob)

	t.Run("concurrent retries share one message ID", func(t *testing.T) {
		for attempt := range 6 {
			t.Run(fmt.Sprint(attempt), func(t *testing.T) {
				t.Parallel()
				res := &pb.MessageResponse{}
				issue(t, g, "message/Send", send, res)
				if res.GetMessage().GetMsgId() != 1 || res.GetMessage().GetContent().GetText().GetText() != "hello from Alice" {
					t.Fatal("send did not return the original message")
				}
			})
		}
	})
	expectNewMessage(t, phoneEvents, alice.Profile.Id, "", 1)
	expectNewMessage(t, desktopEvents, bob.Profile.Id, "", 1)

	computer := loginDevice(t, g, "ci_private_bob", "ci-private-bob-computer")
	if computer.DeviceId == bob.DeviceId {
		t.Fatal("second device reused the first device ID")
	}
	phone := &pb.SyncRequest{SessionToken: bob.SessionToken, PeerId: alice.Profile.Id}
	page := &pb.PageResponse{}
	issue(t, g, "message/Sync", phone, page)
	if len(page.Messages) != 1 || page.Cursor != 1 || page.Messages[0].GetContent().GetText().GetText() != "hello from Alice" {
		t.Fatal("first device did not recover exactly the committed message")
	}
	issue(t, g, "message/ConfirmSync", &pb.ConfirmSyncRequest{
		SessionToken: bob.SessionToken, PeerId: alice.Profile.Id, SyncedThrough: page.Cursor,
	}, &pb.CursorResponse{})
	page = &pb.PageResponse{}
	issue(t, g, "message/Sync", phone, page)
	if len(page.Messages) != 0 {
		t.Fatal("confirmed messages were returned again")
	}
	page = &pb.PageResponse{}
	issue(t, g, "message/Sync", &pb.SyncRequest{SessionToken: computer.SessionToken, PeerId: alice.Profile.Id}, page)
	if len(page.Messages) != 1 || page.Messages[0].MsgId != 1 {
		t.Fatal("one device's sync cursor affected another device")
	}
	batch := &pb.BatchSyncResponse{}
	issue(t, g, "message/BatchSync", &pb.BatchSyncRequest{SessionToken: computer.SessionToken, Positions: []*pb.SyncPosition{{PeerId: alice.Profile.Id}}}, batch)
	if len(batch.Pages) != 1 || batch.Pages[0].PeerId != alice.Profile.Id || batch.Pages[0].GetPage().GetCursor() != 1 || len(batch.Pages[0].Page.Messages) != 1 {
		t.Fatal("batch sync did not recover the private message")
	}
	// The desktop and phone received their updates and both sync reads
	// finished. Ignore contact events that predate the send.
	for len(aliceEvents) > 0 {
		var n mqttpb.Notification
		if err := proto.Unmarshal(<-aliceEvents, &n); err != nil || n.EventType == "message.new" {
			t.Fatalf("unexpected sender notification %q: %v", n.EventType, err)
		}
	}
	checkReadAndRevoke(t, g, alice, bob, aliceEvents, phoneEvents, 1)
}

func checkReadAndRevoke(t *testing.T, g *gateway, alice, bob *userpb.AuthResponse, aliceEvents, bobEvents <-chan []byte, msgID int64) {
	t.Helper()
	for _, side := range []struct{ self, other *userpb.AuthResponse }{{alice, bob}, {bob, alice}} {
		issue(t, g, "user/SetConversationPreferences", &userpb.SetConversationPreferencesRequest{
			SessionToken: side.self.SessionToken, PeerId: side.other.Profile.Id, ShareReadReceipts: proto.Bool(true),
		}, &userpb.PreferencesResponse{})
	}
	issue(t, g, "message/MarkRead", &pb.MarkReadRequest{
		SessionToken: bob.SessionToken, PeerId: alice.Profile.Id, ReadThrough: msgID,
	}, &pb.ReadResponse{})
	expectMessageHint(t, bobEvents, "message.read", alice.Profile.Id, "", 0)
	expectMessageHint(t, aliceEvents, "message.peer_read", bob.Profile.Id, "", 0)

	issue(t, g, "message/Revoke", &pb.MessageRequest{
		SessionToken: alice.SessionToken, PeerId: bob.Profile.Id, MsgId: msgID,
	}, &pb.MessageResponse{})
	expectMessageHint(t, aliceEvents, "message.revoked", bob.Profile.Id, "", msgID)
	expectMessageHint(t, bobEvents, "message.revoked", alice.Profile.Id, "", msgID)
}
