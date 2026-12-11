package core

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
)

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
		if got := string(body["session_token"]); got != "\"token\"" {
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

func TestGatewayBinaryInjectsDefaultSession(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var input userpb.GetMyProfileRequest
		if err := json.NewDecoder(r.Body).Decode(&input); err != nil || input.GetSessionToken() != "active" {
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
