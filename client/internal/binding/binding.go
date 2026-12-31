// Package binding shares the serialized boundary between the native and browser clients.
package binding

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"sync"
	"time"

	"github.com/nyan233/airim/client/core"
	pb "github.com/nyan233/airim/client/pb"
	messagepb "github.com/nyan233/airim/client/pb/message"
	"google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/types/known/anypb"
	"google.golang.org/protobuf/types/known/emptypb"
)

const MaxRequestBytes = 16 * 1024 * 1024

type Client struct {
	runtime *core.Runtime
	ctx     context.Context
	cancel  context.CancelFunc
	mu      sync.RWMutex
}

func Open(url string, opts *core.RuntimeOptions) (*Client, error) {
	return open(url, opts, false)
}

// OpenResident starts exactly one background runtime. Its desktop host drains
// the independent chat and call streams directly, without the C polling ABI.
func OpenResident(url string, opts *core.RuntimeOptions) (*Client, error) {
	return open(url, opts, true)
}

func open(url string, opts *core.RuntimeOptions, resident bool) (*Client, error) {
	gateway, err := core.NewGateway(url)
	if err != nil {
		return nil, err
	}
	runtime, err := core.NewRuntime(gateway, opts)
	if err != nil {
		return nil, err
	}
	ctx, cancel := context.WithCancel(context.Background())
	if resident {
		runtime.SetRealtimeMode(pb.RealtimeMode_BACKGROUND)
	}
	runtime.Start(ctx)
	return &Client{runtime: runtime, ctx: ctx, cancel: cancel}, nil
}

func (c *Client) Runtime() *core.Runtime { return c.runtime }

func (c *Client) Invoke(ctx context.Context, req *pb.InvokeRequest) (*anypb.Any, error) {
	c.mu.RLock()
	defer c.mu.RUnlock()
	if err := c.ctx.Err(); err != nil {
		return nil, err
	}
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	stop := context.AfterFunc(c.ctx, cancel)
	defer stop()
	return c.payload(ctx, req)
}

func (c *Client) Close() error {
	c.cancel()
	c.mu.Lock()
	defer c.mu.Unlock()
	return c.runtime.Close()
}

func (c *Client) HTTPDNSImageOrigin() string {
	return c.runtime.HTTPDNSImageOrigin()
}

func (c *Client) Call(data []byte) ([]byte, error) {
	c.mu.RLock()
	defer c.mu.RUnlock()
	if err := c.ctx.Err(); err != nil {
		return nil, err
	}
	if len(data) > MaxRequestBytes {
		return nil, errors.New("request exceeds 16 MiB")
	}
	request := new(pb.InvokeRequest)
	if err := proto.Unmarshal(data, request); err != nil {
		return nil, fmt.Errorf("decode invoke request: %w", err)
	}
	timeout := 30 * time.Second
	if request.Route == "media/UploadChunk" {
		// A 6 MiB signed part may take longer than a normal RPC. Respect
		// the object client's existing budget; individual cancellation is immediate.
		timeout = 90 * time.Second
	}
	ctx, cancel := context.WithTimeout(c.ctx, timeout)
	defer cancel()
	payload, err := c.payload(ctx, request)
	if err == nil {
		return proto.Marshal(&pb.InvokeResponse{Result: &pb.InvokeResponse_Response{Response: payload}})
	}
	return proto.Marshal(&pb.InvokeResponse{Result: &pb.InvokeResponse_Error{Error: core.ErrorStatus(err)}})
}

func (c *Client) payload(ctx context.Context, request *pb.InvokeRequest) (*anypb.Any, error) {
	if request.GetRoute() == "runtime/Metadata" {
		if err := request.GetRequest().UnmarshalTo(&emptypb.Empty{}); err != nil {
			return nil, err
		}
		return c.runtime.MetadataAny()
	}
	if request.GetRoute() == "runtime/Snapshot" || request.GetRoute() == "runtime/Header" {
		if c.runtime.Paged() != (request.GetRoute() == "runtime/Header") {
			return nil, errors.New("storage protocol mismatch")
		}
		if err := request.GetRequest().UnmarshalTo(&emptypb.Empty{}); err != nil {
			return nil, err
		}
		return c.runtime.SnapshotAny()
	}
	response, err := c.invoke(ctx, request)
	if err != nil {
		return nil, err
	}
	return anypb.New(response)
}

func (c *Client) invoke(ctx context.Context, request *pb.InvokeRequest) (proto.Message, error) {
	switch route := request.GetRoute(); route {
	case "runtime/ControlUpload":
		input := new(pb.UploadControl)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		return c.runtime.ControlUpload(input)
	case "runtime/ContactQR", "runtime/ScanContactQR", "runtime/ScanContactFrame", "runtime/ContactProfile", "runtime/ApplyContact", "runtime/OpenPrivateChat", "runtime/RefreshContacts":
		return c.contact(ctx, request)
	case "runtime/ReadBlocks":
		input := new(messagepb.MessageRequest)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		blocks, err := c.runtime.ReadBlocks(ctx, input.PeerId, input.GroupId, input.MsgId)
		return &messagepb.BlocksResponse{Blocks: blocks}, err
	case "runtime/UploadAvatar":
		input := new(pb.UploadAvatarRequest)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		return c.runtime.UploadAvatar(ctx, input)
	case "runtime/Send", "runtime/SendOnce":
		input := new(messagepb.SendRequest)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		send := c.runtime.SendMessage
		if route == "runtime/SendOnce" {
			send = c.runtime.SendOnce
		}
		entry, err := send(ctx, input)
		return &messagepb.MessageResponse{Message: entry}, err
	case "runtime/Login", "runtime/Register":
		input := new(pb.RuntimeCredentials)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		if route == "runtime/Register" {
			return &emptypb.Empty{}, c.runtime.Register(ctx, input.Account, input.Password, input.Name, input.InvitationCode)
		}
		return &emptypb.Empty{}, c.runtime.Login(ctx, input.Account, input.Password)
	case "runtime/SendText":
		input := new(pb.RuntimeSendText)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		switch {
		case input.PeerId > 0 && input.GroupId == "":
			return &emptypb.Empty{}, c.runtime.Send(ctx, input.PeerId, input.Text)
		case input.PeerId == 0 && input.GroupId != "":
			return &emptypb.Empty{}, c.runtime.SendGroup(ctx, input.GroupId, input.Text)
		default:
			return nil, errors.New("choose one positive peer ID or one group ID")
		}
	case "runtime/SetProxy", "runtime/TestProxy":
		input := new(pb.RuntimeProxy)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		if route == "runtime/TestProxy" {
			return &emptypb.Empty{}, c.runtime.TestProxy(ctx, input.Address)
		}
		return &emptypb.Empty{}, c.runtime.SetProxy(input.Address)
	case "runtime/ProxyAvatar", "runtime/PublicImage":
		input := new(pb.RuntimeAvatarRequest)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		download := c.runtime.ProxyAvatar
		if route == "runtime/PublicImage" {
			download = c.runtime.PublicImage
		}
		data, err := download(ctx, input.Url)
		return &pb.RuntimeAvatarResponse{Data: data}, err
	case "runtime/SetRealtimeMode":
		input := new(pb.RuntimeRealtimeMode)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		if _, ok := pb.RealtimeMode_name[int32(input.Mode)]; !ok {
			return nil, errors.New("unknown realtime mode")
		}
		c.runtime.SetRealtimeMode(input.Mode)
		return &emptypb.Empty{}, nil
	case "runtime/SetActive":
		input := new(pb.RuntimeActive)
		if err := request.GetRequest().UnmarshalTo(input); err != nil {
			return nil, err
		}
		c.runtime.SetActive(input.Active)
		return &emptypb.Empty{}, nil
	case "runtime/Logout", "runtime/Sync":
		if err := request.GetRequest().UnmarshalTo(&emptypb.Empty{}); err != nil {
			return nil, err
		}
		if route == "runtime/Logout" {
			return &emptypb.Empty{}, c.runtime.Logout(ctx)
		}
		return &emptypb.Empty{}, c.runtime.Sync(ctx)
	default:
		if strings.HasPrefix(route, "runtime/") {
			return nil, fmt.Errorf("unknown runtime route %q", route)
		}
		input, err := anypb.UnmarshalNew(request.GetRequest(), proto.UnmarshalOptions{})
		if err != nil {
			return nil, fmt.Errorf("decode invocation payload: %w", err)
		}
		return c.runtime.Invoke(ctx, input, route)
	}
}

// NextEvent returns a single RuntimeEvent, or nil after a timeout.
func (c *Client) NextEvent(timeout time.Duration) ([]byte, error) {
	c.mu.RLock()
	defer c.mu.RUnlock()
	if err := c.ctx.Err(); err != nil {
		return nil, err
	}
	calls := c.runtime.CallEvents()
	select {
	case event, open := <-calls:
		return marshalEvent(event, open)
	default:
	}
	events := c.runtime.Events()
	if timeout == 0 {
		select {
		case event, open := <-events:
			return marshalEvent(event, open)
		default:
			return nil, nil
		}
	}
	timer := time.NewTimer(timeout)
	defer timer.Stop()
	select {
	case <-c.ctx.Done():
		return nil, c.ctx.Err()
	case <-timer.C:
		return nil, nil
	case event, open := <-calls:
		return marshalEvent(event, open)
	case event, open := <-events:
		return marshalEvent(event, open)
	}
}

func marshalEvent(event *pb.RuntimeEvent, open bool) ([]byte, error) {
	if !open {
		return nil, errors.New("event stream closed")
	}
	return proto.Marshal(event)
}

// Handles owns clients until the caller closes their opaque handle. IDs are never reused.
type Handles struct {
	mu      sync.Mutex
	last    uint64
	clients map[uint64]*Client
}

func (h *Handles) Add(client *Client) uint64 {
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.clients == nil {
		h.clients = make(map[uint64]*Client)
	}
	h.last++
	h.clients[h.last] = client
	return h.last
}

func (h *Handles) Get(id uint64) (*Client, error) {
	h.mu.Lock()
	defer h.mu.Unlock()
	client, exists := h.clients[id]
	if !exists {
		return nil, errors.New("invalid or closed client handle")
	}
	return client, nil
}

func (h *Handles) Close(id uint64) error {
	h.mu.Lock()
	client, exists := h.clients[id]
	delete(h.clients, id)
	h.mu.Unlock()
	if !exists {
		return errors.New("invalid or closed client handle")
	}
	return client.Close()
}
