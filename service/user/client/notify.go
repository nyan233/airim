package client

import (
	"context"
	"errors"
	"fmt"

	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

var errRefresh = errors.New("MQTT device route requires refresh")

type ActiveSessions interface {
	ListActiveSessionDevices(context.Context, *userpb.ActiveSessionDevicesRequest) (*userpb.ActiveSessionDevicesResponse, error)
}

// Resolve routes from MQTT and filter by live logins. On a stale generation
// bypass the device cache once, without resending to successful targets.
func PublishHint(ctx context.Context, broker *mqtt.Client, sessions ActiveSessions, userID int64, notification *mqttpb.Notification) error {
	delivered := make(map[string]bool)
	for _, refresh := range []bool{false, true} {
		after := ""
		var stale error
		for {
			page, err := broker.ListDevices(ctx, &mqttpb.ListDevicesRequest{UserId: userID, AfterDeviceId: after, Limit: 100, Refresh: refresh})
			if err != nil {
				return err
			}
			var ids []string
			candidates := make(map[string]*mqttpb.Device)
			for _, d := range page.Devices {
				if d.Online && d.Status == mqttpb.DeviceStatus_DEVICE_ACTIVE && !delivered[d.DeviceId] {
					ids = append(ids, d.DeviceId)
					candidates[d.DeviceId] = d
				}
			}
			if len(ids) > 0 {
				active, err := sessions.ListActiveSessionDevices(ctx, &userpb.ActiveSessionDevicesRequest{DeviceIds: ids})
				if err != nil {
					return err
				}
				var routes []*mqttpb.Device
				for _, id := range active.DeviceIds {
					if d := candidates[id]; d != nil {
						routes = append(routes, d)
					}
				}
				if err := publishRoutes(ctx, userID, notification, routes, delivered, refresh); err != nil {
					if !errors.Is(err, errRefresh) {
						return err
					}
					stale = err
				}
			}
			after = page.NextAfterDeviceId
			if after == "" {
				break
			}
		}
		if stale == nil || refresh {
			return stale
		}
	}
	return nil
}

func publishRoutes(ctx context.Context, userID int64, notification *mqttpb.Notification, routes []*mqttpb.Device, delivered map[string]bool, refreshed bool) error {
	if len(routes) == 0 {
		return nil
	}
	nodes, err := rpc.Discover(ctx, "mqtt")
	if err != nil {
		return err
	}
	addresses := make(map[string]string)
	for _, n := range nodes {
		addresses[n.ID] = n.Address
	}
	groups := make(map[string][]*mqttpb.PublishTarget)
	for _, r := range routes {
		if !delivered[r.DeviceId] {
			groups[r.NodeId] = append(groups[r.NodeId], &mqttpb.PublishTarget{DeviceId: r.DeviceId, ConnectionId: r.ConnectionId})
		}
	}
	var stale error
	for node, targets := range groups {
		addr := addresses[node]
		if addr == "" {
			// After rechecking the authoritative row, a removed slot has no
			// socket we can deliver to. Do not hold up the other devices or
			// declare a connection dead based on DNS alone.
			if refreshed {
				continue
			}
			stale = fmt.Errorf("%w: %w for MQTT node %q", errRefresh, rpc.ErrNoNodes, node)
			continue
		}
		result, err := mqtt.NewClient(addr).Publish(ctx, &mqttpb.PublishRequest{UserId: userID, Targets: targets, Notification: notification})
		if err != nil {
			var remote *rpc.RemoteError
			if errors.As(err, &remote) || ctx.Err() != nil {
				return err
			}
			stale = fmt.Errorf("%w: %w", errRefresh, err)
			continue
		}
		if len(result.Results) != len(targets) {
			return errors.New("incomplete MQTT publish results")
		}
		for i, target := range result.Results {
			if target.GetDeviceId() != targets[i].DeviceId || target.Status == nil {
				return errors.New("invalid MQTT publish result")
			}
			if target.Status.Source == "mqtt" && target.Status.Code == int32(mqttpb.ErrorCode_MQTT_VERSION_CONFLICT) {
				stale = fmt.Errorf("%w: %w", errRefresh, target.HintError())
				continue
			}
			if err := target.HintError(); err != nil {
				return fmt.Errorf("MQTT device publish: %w", err)
			}
			delivered[target.DeviceId] = true
		}
	}
	return stale
}
