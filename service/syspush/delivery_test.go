package syspush

import (
	"context"
	"errors"
	"io"
	"net/http"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	mq "github.com/nyan233/airim/infra/service/mq/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	"github.com/nyan233/airim/service/syspush/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"golang.org/x/oauth2"
	"google.golang.org/protobuf/proto"
)

type fakeEndpoints struct {
	target  *userpb.ResolvedPushEndpoint
	stopped string
	lookups int
}

func (f *fakeEndpoints) ResolvePushEndpoint(context.Context, *userpb.PushBindingRequest) (*userpb.ResolvedPushEndpoint, error) {
	f.lookups++
	return f.target, nil
}
func (f *fakeEndpoints) InvalidatePushEndpoint(_ context.Context, b *userpb.PushBindingRequest) (*userpb.PushEndpointResponse, error) {
	f.stopped = b.BindingRef
	return &userpb.PushEndpointResponse{}, nil
}

type transport func(*http.Request) (*http.Response, error)

func (fn transport) RoundTrip(r *http.Request) (*http.Response, error) { return fn(r) }

func TestDeliveryContract(t *testing.T) {
	now := time.Unix(1700000000, 0)
	binding := strings.Repeat("a", 32)
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "mq"})
	p := &pb.Push{BindingRef: binding, Title: "项目群（2 条未读）", Body: "小林：[图片]", ConversationRef: push.ConversationRef(2, "phone", 3, "group")}
	event, err := push.NewEvent(push.Chat, "event", now.Add(-10*time.Second).UnixMilli(), p)
	if err != nil {
		t.Fatal(err)
	}
	var duplicate *mq.Message
	duplicate, err = push.NewEvent(push.Chat, "event", event.CreatedAtMs, p)
	if err != nil || !proto.Equal(duplicate, event) || strings.Contains(string(event.Payload), "phone") {
		t.Fatal("unstable or disclosive envelope")
	}
	for _, test := range []struct {
		name, platform string
		status         int
		after, body    string
		code           pb.ErrorCode
		invalidate     bool
	}{
		{"android", "android", 200, "", "{}", 0, false},
		{"apple", "ios", 200, "", "{}", 0, false},
		{"mac", "macos", 200, "", "{}", 0, false},
		{"web", "web", 200, "", "{}", 0, false},
		{"quota", "android", 429, "60", "{}", pb.ErrorCode_SYSPUSH_RETRY, false},
		{"over-deadline", "android", 429, "120", "{}", 0, false},
		{"retry", "web", 503, "", "{}", pb.ErrorCode_SYSPUSH_RETRY, false},
		{"invalid", "android", 400, "", "{}", 0, false},
		{"unknown", "web", 0, "", "", pb.ErrorCode_SYSPUSH_UNKNOWN, false},
		{"gone", "android", 404, "", `{"error":{"details":[{"errorCode":"UNREGISTERED"}]}}`, 0, true},
		{"wrong project", "android", 404, "", "{}", 0, false},
	} {
		t.Run(test.name, func(t *testing.T) {
			calls := 0
			users := &fakeEndpoints{target: &userpb.ResolvedPushEndpoint{Platform: test.platform, Fid: strings.Repeat("b", 22), AppId: "test-project"}}
			tr := transport(func(r *http.Request) (*http.Response, error) {
				calls++
				raw, err := io.ReadAll(r.Body)
				if err != nil || r.Method != "POST" || r.URL.String() != "https://fcm.googleapis.com/v1/projects/test-project/messages:send" || r.Header.Get("Authorization") == "" {
					t.Fatal("invalid request")
				}
				text := string(raw)
				for _, field := range []string{p.Title, p.Body, p.ConversationRef, event.PartitionKey, event.EventId, users.target.Fid} {
					if !strings.Contains(text, field) {
						t.Fatal("missing display or routing field")
					}
				}
				if strings.Contains(text, binding) || strings.Contains(text, "phone") {
					t.Fatal("unexpected identifier")
				}
				var doc struct {
					Message struct {
						Data map[string]string `json:"data"`
						Fid  string            `json:"fid"`
					} `json:"message"`
				}
				if jjs.Unmarshal(raw, &doc) != nil || doc.Message.Data["kind"] != push.Chat || doc.Message.Fid != users.target.Fid {
					t.Fatal("invalid data envelope")
				}
				switch test.platform {
				case "web":
					if strings.Contains(text, `"notification"`) || doc.Message.Data["body"] != p.Body || !strings.Contains(text, `"TTL":"110"`) {
						t.Fatal("web should display once via worker")
					}
				case "android":
					if !strings.Contains(text, `"ttl":"110s"`) || !strings.Contains(text, "airim_chat") {
						t.Fatal("missing android channel or ttl")
					}
				default:
					if !strings.Contains(text, "apns-collapse-id") || !strings.Contains(text, `"apns-expiration":"1700000110"`) {
						t.Fatal("missing APNs collapse or deadline")
					}
				}
				if test.status == 0 {
					return nil, errors.New("response lost")
				}
				h := http.Header{}
				if test.after != "" {
					h.Set("Retry-After", test.after)
				}
				return &http.Response{StatusCode: test.status, Body: io.NopCloser(strings.NewReader(test.body)), Header: h}, nil
			})
			s := &Server{users: users, now: func() time.Time { return now }, sender: &fcm{project: "test-project", tokens: oauth2.StaticTokenSource(&oauth2.Token{AccessToken: t.Name()}), http: &http.Client{Transport: tr}}}
			req := &mq.DeliveryRequest{Message: event, SubscriptionId: push.Subscription}
			got, err := s.HandlePush(ctx, req)
			if err != nil || calls != 1 || got.Status.Code != int32(test.code) || got.Retryable != (test.code == pb.ErrorCode_SYSPUSH_RETRY) || test.invalidate != (users.stopped == binding) {
				t.Fatalf("result %v %v calls %d", got, err, calls)
			}
		})
	}
}

func TestDeliverySkipsStaleOrInvalid(t *testing.T) {
	now := time.Now()
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "mq"})
	u := new(fakeEndpoints)
	s := &Server{users: u, sender: new(fcm), now: func() time.Time { return now }}
	e, err := push.NewEvent(push.Test, "admin-test", now.UnixMilli(), &pb.Push{BindingRef: strings.Repeat("b", 32), TestCode: "A1B2C3"})
	if err != nil {
		t.Fatal(err)
	}
	req := &mq.DeliveryRequest{Message: e, SubscriptionId: push.Subscription}
	if out, _ := s.HandlePush(t.Context(), req); out.Status.Code == 0 || u.lookups != 0 {
		t.Fatal("untrusted caller")
	}
	if out, _ := s.HandlePush(ctx, req); out.Status.Code != 0 || u.lookups != 1 {
		t.Fatal("deleted endpoint")
	}
	now = now.Add(push.Lifetime)
	if out, _ := s.HandlePush(ctx, req); out.Status.Code != 0 || u.lookups != 1 {
		t.Fatal("expired")
	}
	req.Message.PartitionKey = "tampered"
	if out, _ := s.HandlePush(ctx, req); out.Status.Code == 0 || u.lookups != 1 {
		t.Fatal("bad partition")
	}
}
