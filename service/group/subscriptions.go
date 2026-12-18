package group

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mp "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/group/client/model"
	"github.com/nyan233/airim/service/group/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	up "github.com/nyan233/airim/service/user/client/pb"
)

func subscriptionChanged(ctx context.Context, tx *db.Tx, uid int64) error {
	state, err := db.First[model.SubscriptionState](ctx, tx, eq("user_id", uid))
	if err != nil {
		return err
	}
	if state == nil {
		_, err = tx.Insert(ctx, &model.SubscriptionState{UserId: uid, Version: 1, Pending: true})
	} else {
		_, err = tx.Update(ctx, state, db.Set{"version": state.Version + 1, "pending": true}, eq("user_id", uid))
	}
	return err
}

func (s *Server) snapshot(ctx context.Context, uid int64) (*mp.SetSubscriptionsRequest, error) {
	req := &mp.SetSubscriptionsRequest{Namespace: "group", UserId: uid}
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		state, err := db.First[model.SubscriptionState](ctx, tx, eq("user_id", uid))
		if err != nil {
			return err
		}
		var rows []model.Member
		if err = tx.Select(ctx, &rows, db.Query{Columns: []string{"group_id"}, Where: []db.Where{eq("user_id", uid)}}); err != nil {
			return err
		}
		req.Version = 0
		if state != nil {
			req.Version = uint64(state.Version)
		}
		req.Topics = make([]string, len(rows))
		for i, row := range rows {
			req.Topics[i] = row.GroupId
		}
		return nil
	})
	return req, err
}

// Resolve the connection before taking a membership snapshot. An older
// request cannot attach its credentials to a replacement connection.
func (s *Server) online(ctx context.Context, uid int64, device string) (map[string]*mp.ConnectionRef, error) {
	online := true
	query := &mp.ListDevicesRequest{UserId: uid, Online: &online, Refresh: true, Limit: 200}
	targets := make(map[string]*mp.ConnectionRef)
	for {
		page, err := s.mqtt.ListDevices(ctx, query)
		if err != nil {
			return nil, err
		}
		for _, d := range page.Devices {
			if !d.Online || d.NodeId == "" || d.ConnectionId == "" {
				continue
			}
			if device == "" {
				targets[d.NodeId] = nil
				continue
			}
			if d.DeviceId == device {
				targets[d.NodeId] = &mp.ConnectionRef{NodeId: d.NodeId, ConnectionId: d.ConnectionId, DeviceId: d.DeviceId}
				return targets, nil
			}
		}
		if page.NextAfterDeviceId == "" {
			return targets, nil
		}
		query.AfterDeviceId = page.NextAfterDeviceId
	}
}

func (s *Server) applySubscriptions(ctx context.Context, uid int64, device string) (uint64, error) {
	targets, err := s.online(ctx, uid, device)
	if err != nil {
		return 0, err
	}
	if len(targets) == 0 {
		if device != "" {
			return 0, errors.New("MQTT connection unavailable")
		}
		return 0, nil
	}
	req, err := s.snapshot(ctx, uid)
	if err != nil {
		return 0, err
	}
	if device != "" {
		active, err := s.users.ListActiveSessionDevices(ctx, &up.ActiveSessionDevicesRequest{DeviceIds: []string{device}, IncludeExpiry: true})
		if err != nil {
			return 0, err
		}
		req.AuthExpiresAt = active.ExpiresAt[device]
		if req.AuthExpiresAt <= time.Now().Unix() {
			return 0, reject(pb.ErrorCode_GROUP_FORBIDDEN, "inactive device login")
		}
	}
	nodes, err := rpc.Discover(ctx, "mqtt")
	if err != nil {
		return 0, err
	}
	version := req.Version
	for _, node := range nodes {
		ref, ok := targets[node.ID]
		if !ok {
			continue
		}
		req.NodeId, req.Connection = node.ID, ref
		res, err := mqtt.NewClient(node.Address).SetSubscriptions(ctx, req)
		if err != nil {
			return 0, err
		}
		version = max(version, res.Version)
		delete(targets, node.ID)
	}
	if len(targets) != 0 {
		return 0, rpc.ErrNoNodes
	}
	if device == "" {
		err = user.PublishHint(ctx, s.mqtt, s.users, uid, &mp.Notification{EventType: "group.membership.changed", EventId: fmt.Sprintf("membership-%d-%d", uid, version), SchemaVersion: 1})
	}
	return version, err
}

func (s *Server) BindSubscriptions(ctx context.Context, req *pb.BindSubscriptionsRequest) (*pb.BindSubscriptionsResponse, error) {
	id, err := s.users.Identity(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if id.DeviceId == "" {
		return nil, reject(pb.ErrorCode_GROUP_FORBIDDEN, "device login required")
	}
	v, err := s.applySubscriptions(ctx, id.UserId, id.DeviceId)
	return &pb.BindSubscriptionsResponse{Version: v}, err
}

func (s *Server) scheduleRefresh() {
	select {
	case s.wake <- struct{}{}:
	default:
	}
}

// Coalesce changes by user, also recovering commits that preceded a crash.
// A concurrent change leaves the newer version pending for the next pass.
func (s *Server) RefreshSubscriptions(ctx context.Context) {
	retry := time.NewTicker(30 * time.Second)
	defer retry.Stop()
	for {
		if err := s.refreshPending(ctx); err != nil && ctx.Err() == nil {
			slog.WarnContext(ctx, "refresh group subscriptions", "error", err)
		}
		select {
		case <-ctx.Done():
			return
		case <-s.wake:
		case <-retry.C:
		}
	}
}
func (s *Server) refreshPending(ctx context.Context) error {
	limit := uint32(128)
	var last int64
	var failed error
	for {
		var rows []model.SubscriptionState
		err := s.db.Select(ctx, &rows, db.Query{Where: []db.Where{eq("pending", true), {Column: "user_id", Comparison: db.Greater, Value: last}}, Order: []db.Order{{Column: "user_id"}}, Limit: &limit})
		if err != nil {
			return err
		}
		for _, row := range rows {
			if ctx.Err() != nil {
				return ctx.Err()
			}
			last = row.UserId
			call, cancel := context.WithTimeout(ctx, 5*time.Second)
			_, err := s.applySubscriptions(call, row.UserId, "")
			cancel()
			if err != nil {
				failed = err
				continue
			}
			if _, err = s.db.Update(ctx, &row, db.Set{"pending": false}, eq("user_id", row.UserId), eq("version", row.Version)); err != nil {
				return err
			}
		}
		if len(rows) < int(limit) {
			return failed
		}
	}
}
