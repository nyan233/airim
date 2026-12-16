package main

import (
	"context"
	"encoding/base64"
	"errors"
	"log/slog"
	"regexp"
	"sync"
	"sync/atomic"
	"time"

	mochi "github.com/mochi-mqtt/server/v2"
	"github.com/mochi-mqtt/server/v2/packets"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	db "github.com/nyan233/airim/infra/service/database/client"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/model"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"google.golang.org/protobuf/proto"
)

var validName = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9_.-]{0,127}$`)

type Server struct {
	mu           sync.Mutex
	store        *databaseStore
	broker       *mochi.Server
	nodeID       string
	active       map[string]*wsConn
	pending      map[string]*wsConn
	handshakes   chan struct{}
	ready        atomic.Bool
	dropped      atomic.Uint64
	authRejected atomic.Uint64
	fatal        error
	stop         context.CancelFunc
}

func newServer(store *databaseStore, nodeID string) (*Server, error) {
	s := &Server{store: store, nodeID: nodeID, active: map[string]*wsConn{}, pending: map[string]*wsConn{}, handshakes: make(chan struct{}, 1)}
	caps := mochi.NewDefaultServerCapabilities()
	caps.MinimumProtocolVersion = 4
	caps.MaximumQos = 1
	caps.MaximumClients = 10000
	caps.MaximumInflight = 64
	caps.MaximumClientWritesPending = 128
	caps.MaximumPacketSize = 256 << 10
	caps.RetainAvailable, caps.SharedSubAvailable, caps.WildcardSubAvailable = 0, 0, 0
	s.broker = mochi.New(&mochi.Options{Capabilities: caps, InlineClient: true, Logger: slog.Default().With("module", "mqtt.broker")})
	if err := s.broker.AddHook(&deviceHook{s: s}, nil); err != nil {
		return nil, err
	}
	return s, nil
}

func resultStatus(err error) *pb.Status {
	status := &pb.Status{Source: "mqtt"}
	if err == nil {
		return status
	}
	var f *fault
	if errors.As(err, &f) {
		status.Code, status.Message = int32(f.code), f.message
	} else {
		status.Code, status.Message = rpcerror.SystemError, "MQTT storage or runtime unavailable"
	}
	return status
}

func (s *Server) failLocked(err error) {
	var f *fault
	if err == nil || errors.As(err, &f) || s.fatal != nil {
		return
	}
	s.fatal = err
	s.ready.Store(false)
	slog.Error("mqtt runtime failure", "error", err)
	if s.stop != nil {
		s.stop()
	}
}

func publicDevice(d *model.Device) *pb.Device {
	if d == nil {
		return nil
	}
	return &pb.Device{DeviceId: d.DeviceId, UserId: d.UserId, Status: pb.DeviceStatus(d.Status), KeyVersion: d.KeyVersion, Online: d.Online, ConnectionId: d.ConnectionId, NodeId: d.NodeId, PresenceVersion: d.PresenceVersion, CreatedAtMs: d.CreatedAtMs, UpdatedAtMs: d.UpdatedAtMs, LastSeenAtMs: d.LastSeenAtMs}
}

func (s *Server) available() error {
	if !s.ready.Load() {
		return reject(pb.ErrorCode_MQTT_BUSY, "MQTT is not ready")
	}
	return nil
}

func validDeviceRequest(req *pb.DeviceRequest) bool {
	return req != nil && req.UserId > 0 && mqttclient.DeviceIDPattern.MatchString(req.DeviceId)
}

func (s *Server) Register(ctx context.Context, req *pb.RegisterRequest) (*pb.RegisterResponse, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if req == nil || req.UserId <= 0 || !validName.MatchString(req.RegistrationId) {
		return &pb.RegisterResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "user_id and registration_id required"))}, nil
	}
	if err := s.available(); err != nil {
		return &pb.RegisterResponse{Status: resultStatus(err)}, nil
	}
	d, err := s.store.register(ctx, req.UserId, req.RegistrationId)
	s.failLocked(err)
	res := &pb.RegisterResponse{Status: resultStatus(err)}
	if err == nil {
		res.Device, res.DeviceKey, res.Topic = publicDevice(d), base64.RawURLEncoding.EncodeToString(d.DeviceKey), mqttclient.DeviceTopic(d.UserId, d.DeviceId)
	}
	return res, nil
}

func (s *Server) Unregister(ctx context.Context, req *pb.DeviceRequest) (*pb.DeviceResponse, error) {
	return s.changeStatus(ctx, req, pb.DeviceStatus_DEVICE_UNREGISTERED)
}
func (s *Server) RevokeDevice(ctx context.Context, req *pb.DeviceRequest) (*pb.DeviceResponse, error) {
	return s.changeStatus(ctx, req, pb.DeviceStatus_DEVICE_REVOKED)
}

func (s *Server) changeStatus(ctx context.Context, req *pb.DeviceRequest, status pb.DeviceStatus) (*pb.DeviceResponse, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if !validDeviceRequest(req) {
		return &pb.DeviceResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid device request"))}, nil
	}
	if err := s.available(); err != nil {
		return &pb.DeviceResponse{Status: resultStatus(err)}, nil
	}
	d, err := s.store.changeStatus(ctx, req.UserId, req.DeviceId, status)
	s.failLocked(err)
	if err == nil {
		if session := s.active[req.DeviceId]; session != nil {
			s.dropLocked(session)
		}
	}
	res := &pb.DeviceResponse{Status: resultStatus(err)}
	if err == nil {
		res.Device = publicDevice(d)
	}
	return res, nil
}

func (s *Server) dropLocked(session *wsConn) {
	session.active.Store(false)
	session.client.Stop(packets.ErrNotAuthorized)
	s.broker.UnsubscribeClient(session.client)
	session.client.ClearInflights()
	if s.active[session.deviceID] == session {
		delete(s.active, session.deviceID)
	}
}

func (s *Server) DisconnectDevice(ctx context.Context, req *pb.DeviceRequest) (*pb.DeviceResponse, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if !validDeviceRequest(req) {
		return &pb.DeviceResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid device request"))}, nil
	}
	if err := s.available(); err != nil {
		return &pb.DeviceResponse{Status: resultStatus(err)}, nil
	}
	var d *model.Device
	err := s.store.transaction(ctx, func(tx *db.Tx) error {
		var err error
		d, err = deviceByID(ctx, tx, req.DeviceId)
		if err != nil {
			return err
		}
		if err = requireOwner(d, req.UserId); err != nil {
			return err
		}
		if req.ConnectionId != "" && req.ConnectionId != d.ConnectionId {
			return reject(pb.ErrorCode_MQTT_VERSION_CONFLICT, "connection generation changed")
		}
		if !d.Online {
			return nil
		}
		return transition(ctx, tx, d, false, d.ConnectionId, d.NodeId, pb.PresenceReason_ADMIN_DISCONNECT)
	})
	s.failLocked(err)
	if err == nil {
		if session := s.active[req.DeviceId]; session != nil {
			s.dropLocked(session)
		}
	}
	res := &pb.DeviceResponse{Status: resultStatus(err)}
	if err == nil {
		res.Device = publicDevice(d)
	}
	return res, nil
}

func (s *Server) ListDevices(ctx context.Context, req *pb.ListDevicesRequest) (*pb.ListDevicesResponse, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if req == nil || req.UserId <= 0 || (req.AfterDeviceId != "" && !mqttclient.DeviceIDPattern.MatchString(req.AfterDeviceId)) || req.Limit > 200 {
		return &pb.ListDevicesResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid device query"))}, nil
	}
	if err := s.available(); err != nil {
		return &pb.ListDevicesResponse{Status: resultStatus(err)}, nil
	}
	count := req.Limit
	if count == 0 {
		count = 50
	}
	rows, err := s.store.list(ctx, req.UserId, req.AfterDeviceId, count+1)
	s.failLocked(err)
	res := &pb.ListDevicesResponse{Status: resultStatus(err)}
	if err != nil {
		return res, nil
	}
	if len(rows) > int(count) {
		res.NextAfterDeviceId = rows[count-1].DeviceId
		rows = rows[:count]
	}
	for i := range rows {
		res.Devices = append(res.Devices, publicDevice(&rows[i]))
	}
	return res, nil
}

func publishTargets(req *pb.PublishRequest) ([]*pb.PublishTarget, error) {
	count := len(req.DeviceIds) + len(req.Targets)
	if count == 0 || count > 100 || len(req.DeviceIds) > 0 && len(req.Targets) > 0 {
		return nil, reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "supply either device_ids or targets")
	}
	targets := req.Targets
	for _, id := range req.DeviceIds {
		targets = append(targets, &pb.PublishTarget{DeviceId: id})
	}
	seen := map[string]bool{}
	for _, target := range targets {
		id := target.GetDeviceId()
		if !mqttclient.DeviceIDPattern.MatchString(id) || seen[id] || len(req.Targets) > 0 && target.ConnectionId == "" {
			return nil, reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid target or duplicate device_id")
		}
		seen[id] = true
	}
	return targets, nil
}

func (s *Server) Publish(ctx context.Context, req *pb.PublishRequest) (*pb.PublishResponse, error) {
	if req.GetUserId() <= 0 || req.Notification == nil || !validName.MatchString(req.Notification.EventId) ||
		!validName.MatchString(req.Notification.EventType) || req.Notification.SchemaVersion == 0 || proto.Size(req.Notification) > 64<<10 {
		return &pb.PublishResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid notification"))}, nil
	}
	targets, err := publishTargets(req)
	if err != nil {
		return &pb.PublishResponse{Status: resultStatus(err)}, nil
	}
	// Serialize publishing with handshake takeover so Mochi's client map and
	// this service's current connection always refer to the same generation.
	select {
	case s.handshakes <- struct{}{}:
		defer func() { <-s.handshakes }()
	case <-ctx.Done():
		return nil, ctx.Err()
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if err := s.available(); err != nil {
		return &pb.PublishResponse{Status: resultStatus(err)}, nil
	}
	notification := proto.Clone(req.Notification).(*pb.Notification)
	if notification.CreatedAtMs == 0 {
		notification.CreatedAtMs = time.Now().UnixMilli()
	}
	data, err := proto.Marshal(notification)
	if err != nil {
		return nil, err
	}
	if len(data) > 64<<10 {
		return &pb.PublishResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "notification exceeds 64 KiB"))}, nil
	}
	res := &pb.PublishResponse{Status: resultStatus(nil)}
	for _, target := range targets {
		id := target.DeviceId
		var d *model.Device
		err := s.store.read(ctx, func(tx *db.Tx) error {
			var err error
			d, err = deviceByID(ctx, tx, id)
			if err != nil {
				return err
			}
			if err = requireOwner(d, req.UserId); err != nil {
				return err
			}
			return requireActive(d)
		})
		s.failLocked(err)
		if err == nil {
			session := s.active[id]
			moved := d.Online && (d.NodeId != s.nodeID || session == nil || session.connectionID != d.ConnectionId)
			stale := target.ConnectionId != "" && (!d.Online || target.ConnectionId != d.ConnectionId || session == nil || !session.active.Load() || session.client.Closed())
			if moved || stale {
				err = reject(pb.ErrorCode_MQTT_VERSION_CONFLICT, "device connection moved")
			} else if !d.Online || session == nil || !session.active.Load() || session.client.Closed() {
				err = reject(pb.ErrorCode_MQTT_OFFLINE, "device offline")
			} else if _, subscribed := session.client.State.Subscriptions.Get(session.topic); !subscribed {
				code := pb.ErrorCode_MQTT_OFFLINE
				if target.ConnectionId != "" {
					code = pb.ErrorCode_MQTT_BUSY
				}
				err = reject(code, "device notification subscription not ready")
			} else if session.client.State.Inflight.Len() >= 64 {
				err = reject(pb.ErrorCode_MQTT_BUSY, "device notification queue full")
			} else {
				before, beforeQuota := s.dropped.Load(), atomic.LoadInt64(&s.broker.Info.InflightDropped)
				if publishErr := s.broker.Publish(session.topic, data, false, 1); publishErr != nil {
					err = reject(pb.ErrorCode_MQTT_BUSY, "notification could not be queued")
				} else if !s.ready.Load() || s.dropped.Load() != before || atomic.LoadInt64(&s.broker.Info.InflightDropped) != beforeQuota || session.client.Closed() {
					err = reject(pb.ErrorCode_MQTT_BUSY, "notification queue unavailable")
				}
			}
		}
		res.Results = append(res.Results, &pb.PublishResult{DeviceId: id, Status: resultStatus(err)})
	}
	return res, nil
}

func (s *Server) GetNodeStatus(context.Context, *pb.NodeStatusRequest) (*pb.NodeStatusResponse, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	return &pb.NodeStatusResponse{Status: resultStatus(nil), Ready: s.ready.Load(), NodeId: s.nodeID, OnlineDevices: uint64(len(s.active)), PresenceTopic: mqttclient.PresenceTopic, PresencePartitions: mqttclient.PresencePartitions}, nil
}
