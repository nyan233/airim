package core

import (
	"context"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"

	"github.com/nyan233/airim/client/pb"
	gatewaypb "github.com/nyan233/airim/client/pb/gateway"
	messagepb "github.com/nyan233/airim/client/pb/message"
	"github.com/nyan233/airim/client/pb/rpcerror"
	userpb "github.com/nyan233/airim/client/pb/user"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
)

func TestRegistrationForwardsInvitation(t *testing.T) {
	const invitation = "abcdef0123456789"
	for _, tc := range []struct {
		name string
		call func(context.Context, *Runtime) error
	}{
		{"Register", func(ctx context.Context, runtime *Runtime) error {
			return runtime.Register(ctx, "account", "password", "name", invitation)
		}},
		{"Invoke", func(ctx context.Context, runtime *Runtime) error {
			input := &userpb.RegisterRequest{
				Account: "account", Password: "password", Name: "name",
				DeviceInstanceId: "caller-device", InvitationCode: invitation,
			}
			wire, err := proto.Marshal(input)
			if err != nil {
				return err
			}
			if err := proto.Unmarshal(wire, input); err != nil {
				return err
			}
			_, err = runtime.Invoke(ctx, input, "user/Register")
			if input.GetDeviceInstanceId() != "caller-device" {
				t.Fatal("Invoke modified the caller's protobuf request")
			}
			return err
		}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			devices := make(chan string, 1)
			server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				if r.Method != http.MethodPost || r.URL.Path != "/api/user/Register" {
					t.Errorf("unexpected route %s %s", r.Method, r.URL.Path)
				}
				var input userpb.RegisterRequest
				if err := json.NewDecoder(r.Body).Decode(&input); err != nil {
					t.Error(err)
				}
				if input.GetInvitationCode() != invitation ||
					input.GetAccount() != "account" || input.GetPassword() != "password" || input.GetName() != "name" {
					t.Error("registration request lost its invitation or credentials")
				}
				devices <- input.GetDeviceInstanceId()
				_, _ = io.WriteString(w, `{"status":{"source":"user","code":10007,"message":"invitation used"}}`)
			}))
			defer server.Close()
			gateway, err := NewGateway(server.URL)
			if err != nil {
				t.Fatal(err)
			}
			runtime, err := NewRuntime(gateway, nil)
			if err != nil {
				t.Fatal(err)
			}
			defer runtime.Close()
			err = tc.call(t.Context(), runtime)
			var typed *UserError
			if !errors.As(err, &typed) || typed.Code != userpb.ErrorCode_USER_INVITATION_CODE_USED {
				t.Fatalf("expected a typed used-invitation error, got %v", err)
			}
			if device := <-devices; device == "" || device != runtime.Snapshot().GetDeviceInstanceId() {
				t.Fatalf("registration used unexpected device %q", device)
			}
		})
	}
}

func TestLegacyStatusCodes(t *testing.T) {
	// Captured with the old service-specific enum fields. Gateway uses a
	// different tag order. Both responses forward errors originating in user.
	for _, tc := range []struct {
		name  string
		reply proto.Message
		wire  string
		code  int32
	}{
		{"missing status", &messagepb.MessageResponse{}, "", rpcerror.Success},
		{"empty status", &messagepb.MessageResponse{}, "0a00", rpcerror.Success},
		{"system", &messagepb.MessageResponse{}, "0a170a047573657210ffffffffffffffffff011a04646f776e", rpcerror.SystemError},
		{"gateway system", &gatewaypb.Status{}, "08ffffffffffffffffff011204646f776e1a0475736572", rpcerror.SystemError},
		{"business", &messagepb.MessageResponse{}, "0a0f0a047573657210974e1a04646f776e", int32(userpb.ErrorCode_USER_INVITATION_CODE_USED)},
	} {
		t.Run(tc.name, func(t *testing.T) {
			wire, err := hex.DecodeString(tc.wire)
			if err != nil {
				t.Fatal(err)
			}
			if err := proto.Unmarshal(wire, tc.reply); err != nil {
				t.Fatal(err)
			}
			switch reply := tc.reply.(type) {
			case *gatewaypb.Status:
				err = serviceError(rpcerror.FromStatus(reply.GetSource(), reply.GetCode(), reply.GetMessage()))
			case gatewayReply:
				err = serviceError(reply.GetStatus().RPCError())
			default:
				t.Fatalf("unexpected reply %T", reply)
			}
			if tc.code == rpcerror.Success {
				if err != nil {
					t.Fatal(err)
				}
				return
			}
			var remote *rpcerror.RemoteError
			if !errors.As(err, &remote) || remote.Source != "user" || remote.Code != tc.code || remote.Message != "down" {
				t.Fatalf("lost original error: %v", err)
			}
			var common *CommonError
			var user *UserError
			if tc.code == rpcerror.SystemError {
				if !errors.As(err, &common) || common.Code != rpcerror.ErrorCode_SYSTEM_ERROR || errors.As(err, &user) {
					t.Fatalf("expected a common system error, got %T", err)
				}
			} else if !errors.As(err, &user) || user.Code != userpb.ErrorCode_USER_INVITATION_CODE_USED {
				t.Fatalf("expected the source service's business code, got %v", err)
			}
			if got := ErrorStatus(err); got.Source != "user" || got.Code != tc.code || got.Message != "down" {
				t.Fatalf("binding error = %v", got)
			}
		})
	}
}

func TestChatDefaultsProtectOutgoingMessages(t *testing.T) {
	var sends atomic.Int32
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("IM_SESSION_ID") != "test" {
			t.Error("missing session")
		}
		switch r.URL.Path {
		case "/api/user/GetChatDefaults", "/api/user/SetChatDefaults":
			if r.URL.Path == "/api/user/SetChatDefaults" {
				data, _ := io.ReadAll(r.Body)
				if string(data) != `{"share_read_receipts":false}` {
					t.Errorf("incorrect patch: %s", data)
				}
			}
			io.WriteString(w, `{"defaults":{"e2ee":true}}`)
		case "/api/user/GetConversationPreferences":
			data, _ := io.ReadAll(r.Body)
			if string(data) != `{"peer_id":2}` {
				t.Errorf("unexpected preference query: %s", data)
			}
			io.WriteString(w, `{"preferences":{"e2ee":true}}`)
		case "/api/message/Send":
			sends.Add(1)
			io.WriteString(w, `{}`)
		default:
			t.Errorf("unexpected route %s", r.URL.Path)
		}
	}))
	defer server.Close()
	g, err := NewGateway(server.URL)
	if err != nil {
		t.Fatal(err)
	}
	for route, req := range map[string]proto.Message{
		"user/GetChatDefaults": &userpb.GetChatDefaultsRequest{SessionToken: "test"},
		"user/SetChatDefaults": &userpb.SetChatDefaultsRequest{SessionToken: "test", ShareReadReceipts: proto.Bool(false)},
	} {
		if res, err := g.Invoke(t.Context(), req, route); err != nil || !res.(*userpb.ChatDefaultsResponse).Defaults.E2Ee {
			t.Fatal(res, err)
		}
	}
	send := &messagepb.SendRequest{SessionToken: "test", PeerId: 2, Kind: messagepb.Kind_KIND_TEXT}
	_, err = g.Invoke(t.Context(), send, "message/Send")
	var typed *MessageError
	if !errors.As(err, &typed) || typed.Code != messagepb.ErrorCode_MESSAGE_E2EE_REQUIRED || sends.Load() != 0 {
		t.Fatalf("ordinary message reached gateway or wrong error: %v", err)
	}
	send.Kind = messagepb.Kind_KIND_ENCRYPTED
	if _, err := g.Invoke(t.Context(), send, "message/Send"); err != nil || sends.Load() != 1 {
		t.Fatalf("private send: %v", err)
	}
}

func TestGatewayPreservesForwardedServiceError(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost || r.URL.Path != "/api/message/Send" {
			t.Errorf("unexpected call %s %s", r.Method, r.URL.Path)
			w.WriteHeader(http.StatusNotFound)
			return
		}
		raw, err := io.ReadAll(r.Body)
		if err != nil {
			t.Error(err)
		}
		var body map[string]json.RawMessage
		if err := json.Unmarshal(raw, &body); err != nil {
			t.Error(err)
		}
		if got := r.Header.Get("IM_SESSION_ID"); got != "token" || len(body["session_token"]) != 0 {
			t.Errorf("unexpected session token %s", got)
		}
		if got := string(body["content"]); got != "{\"text\":{\"text\":\"hello\"}}" {
			t.Errorf("unexpected content shape %s", got)
		}
		_, _ = io.WriteString(w, `{"status":{"source":"user","code":10001,"message":"session expired"}}`)
	}))
	defer server.Close()
	gateway, err := NewGateway(server.URL)
	if err != nil {
		t.Fatal(err)
	}
	req := &messagepb.SendRequest{
		SessionToken: "token",
		Content:      &messagepb.MessageContent{Body: &messagepb.MessageContent_Text{Text: &messagepb.TextContent{Text: "hello"}}},
	}
	_, err = gateway.Invoke(t.Context(), req, "message/Send")
	var typed *UserError
	var remote *rpcerror.RemoteError
	if !errors.As(err, &typed) || typed.Code != userpb.ErrorCode_USER_UNAUTHENTICATED ||
		!errors.As(err, &remote) || remote.Source != "user" || remote.Message != "session expired" {
		t.Fatalf("unexpected forwarded error %v", err)
	}

	_, err = gateway.Invoke(t.Context(), req, "message/AuthorizeMedia")
	if err == nil || !strings.Contains(err.Error(), "unknown public gateway route") {
		t.Fatalf("unexpected private route result %v", err)
	}
}

func TestGatewayPreservesHTTPFailureMetadata(t *testing.T) {
	for _, tc := range []struct {
		name       string
		httpStatus int
		retryAfter string
		body       string
		code       int32
		proxy      bool
		message    string
	}{
		{
			name: "login required", httpStatus: http.StatusUnauthorized,
			body: `{"status":{"source":"gateway","code":10007,"message":"login required"}}`,
			code: int32(gatewaypb.ErrorCode_GATEWAY_UNAUTHENTICATED), message: "login required",
		},
		{
			name: "rate limit", httpStatus: http.StatusTooManyRequests, retryAfter: "3",
			body: `{"status":{"source":"gateway","code":10004,"message":"rate limited"}}`,
			code: int32(gatewaypb.ErrorCode_GATEWAY_RATE_LIMITED), message: "rate limited",
		},
		{
			name: "limiter unavailable", httpStatus: http.StatusServiceUnavailable,
			body: `{"status":{"source":"gateway","code":10005,"message":"limiter unavailable"}}`,
			code: int32(gatewaypb.ErrorCode_GATEWAY_LIMITER_UNAVAILABLE), message: "limiter unavailable",
		},
		{
			name: "proxy failure", httpStatus: http.StatusBadGateway, retryAfter: "Wed, 21 Oct 2026 07:28:00 GMT",
			body: "<html>Bad Gateway</html>", code: rpcerror.SystemError, proxy: true,
			message: "gateway HTTP 502 (request ID req-123)",
		},
	} {
		t.Run(tc.name, func(t *testing.T) {
			var calls atomic.Int32
			server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
				calls.Add(1)
				w.Header().Set("X-Request-ID", "req-123")
				if tc.retryAfter != "" {
					w.Header().Set("Retry-After", tc.retryAfter)
				}
				w.WriteHeader(tc.httpStatus)
				_, _ = io.WriteString(w, tc.body)
			}))
			defer server.Close()
			gateway, err := NewGateway(server.URL)
			if err != nil {
				t.Fatal(err)
			}
			ctx := t.Context()
			req := &userpb.LoginRequest{}
			_, err = gateway.Invoke(ctx, req, "user/Login")
			var transport *HTTPError
			if !errors.As(err, &transport) || transport.Status != tc.httpStatus ||
				transport.RequestID != "req-123" || transport.RetryAfter != tc.retryAfter {
				t.Fatalf("unexpected transport error %+v", transport)
			}
			var typed *GatewayError
			var remote *rpcerror.RemoteError
			if tc.proxy {
				if errors.As(err, &typed) || errors.As(err, &remote) {
					t.Fatalf("proxy response returned a structured service error: %v", err)
				}
			} else if !errors.As(err, &typed) || int32(typed.Code) != tc.code ||
				!errors.As(err, &remote) || remote.Source != "gateway" || remote.Code != tc.code || remote.Message != tc.message {
				t.Fatalf("unexpected structured HTTP error %v", err)
			}
			if tc.httpStatus == http.StatusUnauthorized && definitiveFailure(err) {
				t.Fatal("gateway session expiry must not discard pending messages")
			}
			if calls.Load() != 1 {
				t.Fatalf("Invoke made %d attempts, want 1", calls.Load())
			}

			input, err := anypb.New(req)
			if err != nil {
				t.Fatal(err)
			}
			wire, err := proto.Marshal(&pb.InvokeRequest{Route: "user/Login", Request: input})
			if err != nil {
				t.Fatal(err)
			}
			output, err := gateway.InvokeBinary(ctx, wire)
			if err != nil {
				t.Fatal(err)
			}
			var reply pb.InvokeResponse
			if err := proto.Unmarshal(output, &reply); err != nil {
				t.Fatal(err)
			}
			want := &pb.ServiceError{
				Source: "gateway", Code: tc.code, Message: tc.message,
				HttpStatus: int32(tc.httpStatus), RequestId: "req-123", RetryAfter: tc.retryAfter,
			}
			if !proto.Equal(reply.GetError(), want) {
				t.Fatalf("FFI error = %v, want %v", reply.GetError(), want)
			}
			if calls.Load() != 2 {
				t.Fatalf("InvokeBinary made %d attempts, want 1", calls.Load()-1)
			}
		})
	}
}

func TestGatewayBinaryInjectsDefaultSession(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var input userpb.GetMyProfileRequest
		if err := json.NewDecoder(r.Body).Decode(&input); err != nil || input.GetSessionToken() != "" || r.Header.Get("IM_SESSION_ID") != "active" {
			t.Errorf("unexpected input %q (%v)", input.GetSessionToken(), err)
		}
		_, _ = io.WriteString(w, `{"profile":{"id":9007199254740993}}`)
	}))
	defer server.Close()
	gateway, err := NewGateway(server.URL)
	if err != nil {
		t.Fatal(err)
	}
	input, err := anypb.New(&userpb.GetMyProfileRequest{})
	if err != nil {
		t.Fatal(err)
	}
	wire, err := proto.Marshal(&pb.InvokeRequest{Route: "user/GetMyProfile", Request: input})
	if err != nil {
		t.Fatal(err)
	}
	data, err := gateway.InvokeBinaryWithSession(t.Context(), wire, "active")
	if err != nil {
		t.Fatal(err)
	}
	var reply pb.InvokeResponse
	if err := proto.Unmarshal(data, &reply); err != nil {
		t.Fatal(err)
	}
	var result userpb.MyProfileResponse
	if err := reply.GetResponse().UnmarshalTo(&result); err != nil || result.GetProfile().GetId() != 9007199254740993 {
		t.Fatalf("unexpected decoded result %s (%v)", reply.String(), err)
	}
}

func TestFileFramesStayLocal(t *testing.T) {
	for _, route := range []string{"media/BeginUpload", "media/UploadChunk", "media/DownloadChunk"} {
		if _, ok := publicRoutes[route]; ok {
			t.Fatalf("unexpected HTTP route %s", route)
		}
	}
}
