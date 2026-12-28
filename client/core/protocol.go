package core

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/url"
	"strings"
	"time"

	"github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	gatewaypb "github.com/nyan233/airim/infra/service/gateway/client/pb"
	botpb "github.com/nyan233/airim/service/bot/client/pb"
	callpb "github.com/nyan233/airim/service/call/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	keypb "github.com/nyan233/airim/service/key/client/pb"
	mediapb "github.com/nyan233/airim/service/media/client/pb"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	timelinepb "github.com/nyan233/airim/service/timeline/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protoreflect"
	"google.golang.org/protobuf/reflect/protoregistry"
	"google.golang.org/protobuf/types/known/anypb"
)

// Gateway calls the public AirIM RPC methods over HTTP.
type Gateway struct {
	baseURL      string
	canonicalURL string
	http         *http.Client
}

func NewGateway(baseURL string) (*Gateway, error) {
	parsed, err := url.Parse(baseURL)
	if err != nil || parsed.Hostname() == "" || (parsed.Scheme != "http" && parsed.Scheme != "https") ||
		parsed.RawQuery != "" || parsed.ForceQuery || strings.Contains(baseURL, "#") || parsed.User != nil {
		return nil, errors.New("gateway URL must be an HTTP or HTTPS base URL")
	}
	return &Gateway{
		baseURL:      strings.TrimRight(parsed.String(), "/"),
		canonicalURL: canonicalGatewayURL(*parsed),
		http: &http.Client{
			Timeout: 15 * time.Second,
			CheckRedirect: func(*http.Request, []*http.Request) error {
				return http.ErrUseLastResponse
			},
		},
	}, nil
}

func canonicalGatewayURL(endpoint url.URL) string {
	host, port := endpoint.Hostname(), endpoint.Port()
	if !strings.Contains(host, "%") {
		host = strings.ToLower(host)
	}
	if endpoint.Scheme == "http" && port == "80" || endpoint.Scheme == "https" && port == "443" {
		port = ""
	}
	switch {
	case port != "":
		endpoint.Host = net.JoinHostPort(host, port)
	case strings.Contains(host, ":"):
		endpoint.Host = "[" + host + "]"
	default:
		endpoint.Host = host
	}
	return strings.TrimRight(endpoint.String(), "/")
}

// Public RPC allowlist defines the IM methods supported by this client.
var publicRoutes = gatewayMethods(map[string]string{
	"call":     "Invite Accept Reject Hangup Signal Sync",
	"user":     "Register Login Logout SearchProfiles IssueContactQR ResolveContactQR GetProfile GetMyProfile UpdateProfile ApplyAvatarUpload SetAvatar RefreshSession GetChatDefaults SetChatDefaults GetConversationPreferences SetConversationPreferences ListBlockedUsers",
	"timeline": "GetSettings SetSettings GetPeerPermission SetPeerPermission PublishPost RevokePost GetPost ListFeed ListUserPosts ListLikes ListComments SetLike AddComment ListNotifications MarkNotificationsRead CheckVisibility",
	"contact":  "Get Apply Respond Remove Update List",
	"bot":      "ListMarket GetBot PreviewInvitation InstallBot UpdatePermissions RemoveBot ListInstallations GetInteractions InvokeCommand InvokeCallback",
	"message":  "Send Revoke ListBlocks CancelStream Sync BatchSync History ConfirmSync CheckStatus MarkRead GetReadState ListConversations ListGroupConversations",
	"group":    "Create Get Update AddMember RemoveMember SetMember ListMembers ListMyGroups BindSubscriptions",
	"media":    "PreUpload CompleteUpload Get",
	"key":      "Publish Revoke List",
})

func gatewayMethods(services map[string]string) map[string]protoreflect.MethodDescriptor {
	methods := make(map[string]protoreflect.MethodDescriptor)
	for name, list := range services {
		desc, err := protoregistry.GlobalFiles.FindDescriptorByName(protoreflect.FullName("airim." + name + "." + name))
		if err != nil {
			panic(err)
		}
		service := desc.(protoreflect.ServiceDescriptor)
		for _, method := range strings.Fields(list) {
			desc := service.Methods().ByName(protoreflect.Name(method))
			if desc == nil {
				panic("unknown gateway method " + name + "/" + method)
			}
			methods[name+"/"+method] = desc
		}
	}
	return methods
}

// Invoke executes a public gateway method or local key operation.
func (g *Gateway) Invoke(ctx context.Context, req proto.Message, route string) (proto.Message, error) {
	if strings.HasPrefix(route, "local/") {
		return g.invokeLocal(ctx, req, route)
	}
	method, ok := publicRoutes[route]
	if !ok {
		return nil, fmt.Errorf("unknown public gateway route %q", route)
	}
	if req == nil || !req.ProtoReflect().IsValid() || req.ProtoReflect().Descriptor() != method.Input() {
		return nil, fmt.Errorf("%s requires a %s request", route, method.Input().FullName())
	}
	// Recheck before any ordinary direct message leaves this device. This
	// also covers the terminal, queued retries and changes on another device.
	if send, ok := req.(*messagepb.SendRequest); ok && send.PeerId > 0 && send.Kind != messagepb.Kind_KIND_ENCRYPTED {
		prefs, err := g.Invoke(ctx, &userpb.GetConversationPreferencesRequest{
			SessionToken: send.SessionToken, PeerId: send.PeerId,
		}, "user/GetConversationPreferences")
		if err != nil {
			return nil, err
		}
		p := prefs.(*userpb.PreferencesResponse).Preferences
		if p == nil {
			return nil, errors.New("missing conversation preferences")
		}
		if p.E2Ee {
			return nil, serviceError(&rpcerror.RemoteError{Source: "message",
				Code: int32(messagepb.ErrorCode_MESSAGE_E2EE_REQUIRED), Message: "this conversation requires end-to-end encryption"})
		}
	}
	replyType, err := protoregistry.GlobalTypes.FindMessageByName(method.Output().FullName())
	if err != nil {
		return nil, err
	}
	reply := replyType.New().Interface()

	// Do not mutate the caller's protobuf; session_token remains an internal API field.
	wireRequest := proto.Clone(req)
	message := wireRequest.ProtoReflect()
	field := message.Descriptor().Fields().ByName("session_token")
	var token string
	if field != nil && field.Kind() == protoreflect.StringKind {
		token = message.Get(field).String()
		message.Clear(field)
	}
	data, err := json.Marshal(wireRequest)
	if err != nil {
		return nil, fmt.Errorf("encode %s request: %w", route, err)
	}
	httpReq, err := http.NewRequestWithContext(ctx, http.MethodPost, g.baseURL+"/api/"+route, bytes.NewReader(data))
	if err != nil {
		return nil, err
	}
	httpReq.Header.Set("Content-Type", "application/json")
	if token != "" {
		httpReq.Header.Set("IM_SESSION_ID", token)
	}
	res, err := g.http.Do(httpReq)
	if err != nil {
		return nil, err
	}
	defer res.Body.Close()
	if res.StatusCode != http.StatusOK {
		return nil, gatewayHTTPError(res)
	}
	const maxResponseBody = 32 << 20
	data, err = io.ReadAll(io.LimitReader(res.Body, maxResponseBody+1))
	if err != nil {
		return nil, err
	}
	if len(data) > maxResponseBody {
		return nil, fmt.Errorf("%s response exceeded %d bytes", route, maxResponseBody)
	}
	data = bytes.TrimSpace(data)
	if len(data) == 0 || data[0] != '{' {
		return nil, fmt.Errorf("%s returned a non-object response", route)
	}
	if err := json.Unmarshal(data, reply); err != nil {
		return nil, fmt.Errorf("decode %s response: %w", route, err)
	}
	if err := reply.(interface{ RPCError() error }).RPCError(); err != nil {
		return nil, serviceError(err)
	}
	return reply, nil
}

type HTTPError struct {
	Status    int
	RequestID string
	// RetryAfter is the raw HTTP Retry-After value.
	RetryAfter string
	cause      error
}

func (e *HTTPError) Error() string {
	if e.cause != nil {
		return fmt.Sprintf("gateway HTTP %d (request ID %s): %v", e.Status, e.RequestID, e.cause)
	}
	return fmt.Sprintf("gateway HTTP %d (request ID %s)", e.Status, e.RequestID)
}

func (e *HTTPError) Unwrap() error { return e.cause }

func gatewayHTTPError(res *http.Response) *HTTPError {
	result := &HTTPError{
		Status: res.StatusCode, RequestID: res.Header.Get("X-Request-ID"),
		RetryAfter: res.Header.Get("Retry-After"),
	}
	const maxErrorBody = 64 << 10
	data, err := io.ReadAll(io.LimitReader(res.Body, maxErrorBody+1))
	if err != nil || len(data) > maxErrorBody {
		return result
	}
	var reply struct {
		Status *gatewaypb.Status `json:"status"`
	}
	if err := json.Unmarshal(data, &reply); err != nil {
		return result
	}
	if status := reply.Status; status.GetSource() != "" {
		result.cause = serviceError(status.RPCError())
	}
	return result
}

// ServiceError carries either a common code or the originating service's business enum.
// It unwraps to the original source, code and message for forwarded errors.
type ServiceError[Code ~int32] struct {
	Code Code
	*rpcerror.RemoteError
}

type CommonError = ServiceError[rpcerror.ErrorCode]
type GatewayError = ServiceError[gatewaypb.ErrorCode]
type UserError = ServiceError[userpb.ErrorCode]
type TimelineError = ServiceError[timelinepb.ErrorCode]
type ContactError = ServiceError[contactpb.ErrorCode]
type GroupError = ServiceError[grouppb.ErrorCode]
type KeyError = ServiceError[keypb.ErrorCode]
type MediaError = ServiceError[mediapb.ErrorCode]
type BotError = ServiceError[botpb.ErrorCode]
type CallError = ServiceError[callpb.ErrorCode]
type MessageError = ServiceError[messagepb.ErrorCode]

func (e *ServiceError[Code]) Unwrap() error { return e.RemoteError }

func serviceError(err error) error {
	var remote *rpcerror.RemoteError
	if !errors.As(err, &remote) {
		return err
	}
	if remote.Code == rpcerror.SystemError {
		return &CommonError{Code: rpcerror.ErrorCode_SYSTEM_ERROR, RemoteError: remote}
	}
	switch remote.Source {
	case "gateway":
		return &GatewayError{Code: gatewaypb.ErrorCode(remote.Code), RemoteError: remote}
	case "user":
		return &UserError{Code: userpb.ErrorCode(remote.Code), RemoteError: remote}
	case "timeline":
		return &TimelineError{Code: timelinepb.ErrorCode(remote.Code), RemoteError: remote}
	case "contact":
		return &ContactError{Code: contactpb.ErrorCode(remote.Code), RemoteError: remote}
	case "group":
		return &GroupError{Code: grouppb.ErrorCode(remote.Code), RemoteError: remote}
	case "key":
		return &KeyError{Code: keypb.ErrorCode(remote.Code), RemoteError: remote}
	case "media":
		return &MediaError{Code: mediapb.ErrorCode(remote.Code), RemoteError: remote}
	case "bot":
		return &BotError{Code: botpb.ErrorCode(remote.Code), RemoteError: remote}
	case "call":
		return &CallError{Code: callpb.ErrorCode(remote.Code), RemoteError: remote}
	case "message":
		return &MessageError{Code: messagepb.ErrorCode(remote.Code), RemoteError: remote}
	default:
		return err
	}
}

// ErrorStatus serializes an invocation error for language bindings.
func ErrorStatus(err error) *pb.ServiceError {
	if err == nil {
		return nil
	}
	result := &pb.ServiceError{Source: "client", Code: rpcerror.SystemError}
	var transport *HTTPError
	if errors.As(err, &transport) {
		result.Source = "gateway"
		result.HttpStatus = int32(transport.Status)
		result.RequestId = transport.RequestID
		result.RetryAfter = transport.RetryAfter
		result.Message = transport.Error()
	}
	var remote *rpcerror.RemoteError
	if errors.As(err, &remote) {
		result.Source, result.Code, result.Message = remote.Source, remote.Code, remote.Message
	} else if transport == nil {
		result.Message = err.Error()
	}
	return result
}

// InvokeBinary sends protobuf envelopes across language boundaries.
func (g *Gateway) InvokeBinary(ctx context.Context, data []byte) ([]byte, error) {
	return g.InvokeBinaryWithSession(ctx, data, "")
}

// InvokeBinaryWithSession fills an empty session_token field from the active session.
func (g *Gateway) InvokeBinaryWithSession(ctx context.Context, data []byte, token string) ([]byte, error) {
	var input pb.InvokeRequest
	if err := proto.Unmarshal(data, &input); err != nil {
		return nil, fmt.Errorf("decode invocation: %w", err)
	}
	reply, err := g.invokeEnvelope(ctx, &input, token)
	if err != nil {
		reply = &pb.InvokeResponse{Result: &pb.InvokeResponse_Error{Error: ErrorStatus(err)}}
	}
	return proto.Marshal(reply)
}

func (g *Gateway) invokeEnvelope(ctx context.Context, input *pb.InvokeRequest, token string) (*pb.InvokeResponse, error) {
	req, err := anypb.UnmarshalNew(input.GetRequest(), proto.UnmarshalOptions{})
	if err != nil {
		return nil, fmt.Errorf("decode invocation payload: %w", err)
	}
	if token != "" {
		message := req.ProtoReflect()
		field := message.Descriptor().Fields().ByName("session_token")
		if field != nil && !field.IsList() && !field.IsMap() && field.Kind() == protoreflect.StringKind && message.Get(field).String() == "" {
			message.Set(field, protoreflect.ValueOfString(token))
		}
	}
	reply, err := g.Invoke(ctx, req, input.GetRoute())
	if err != nil {
		return nil, err
	}
	payload, err := anypb.New(reply)
	if err != nil {
		return nil, err
	}
	return &pb.InvokeResponse{Result: &pb.InvokeResponse_Response{Response: payload}}, nil
}
