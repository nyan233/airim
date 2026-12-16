package client

import (
	"context"
	"errors"
	"fmt"

	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	names "github.com/nyan233/airim/infra/service/nameserver/client"
	nspb "github.com/nyan233/airim/infra/service/nameserver/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

var errRefresh = errors.New("MQTT device route requires refresh")

type ActiveSessions interface {
	ListActiveSessionDevices(context.Context, *userpb.ActiveSessionDevicesRequest) (*userpb.ActiveSessionDevicesResponse, error)
	ListDeviceRoutes(context.Context, *userpb.DeviceRoutesRequest) (*userpb.DeviceRoutesResponse, error)
}

// PublishHint uses the user's projection first. Refresh once from the MQTT
// device table on a cold route, takeover or lost node. Never send Publish to
// the load-balanced service address, including on retry.
func PublishHint(ctx context.Context, broker *mqtt.Client, sessions ActiveSessions, userID int64, notification *mqttpb.Notification) error {
	delivered := make(map[string]bool)
	refresh := false
	after := ""
	for {
		page, err := sessions.ListDeviceRoutes(ctx, &userpb.DeviceRoutesRequest{UserId: userID, AfterDeviceId: after})
		if err != nil {
			return err
		}
		err = publishRoutes(ctx, userID, notification, page.Routes, delivered)
		if err != nil && !errors.Is(err, errRefresh) {
			return err
		}
		refresh = refresh || page.NeedsRefresh || err != nil
		after = page.NextAfterDeviceId
		if after == "" {
			break
		}
	}
	if !refresh {
		return nil
	}
	for {
		page, err := broker.ListDevices(ctx, &mqttpb.ListDevicesRequest{UserId: userID, AfterDeviceId: after, Limit: 100})
		if err != nil {
			return err
		}
		var ids []string
		devices := make(map[string]*mqttpb.Device)
		for _, d := range page.Devices {
			if d.Online && !delivered[d.DeviceId] {
				ids = append(ids, d.DeviceId)
				devices[d.DeviceId] = d
			}
		}
		if len(ids) > 0 {
			active, err := sessions.ListActiveSessionDevices(ctx, &userpb.ActiveSessionDevicesRequest{DeviceIds: ids})
			if err != nil {
				return err
			}
			var routes []*userpb.DeviceRoute
			for _, id := range active.DeviceIds {
				if d := devices[id]; d != nil {
					routes = append(routes, &userpb.DeviceRoute{DeviceId: id, NodeId: d.NodeId, ConnectionId: d.ConnectionId, PresenceVersion: d.PresenceVersion})
				}
			}
			if err := publishRoutes(ctx, userID, notification, routes, delivered); err != nil {
				return err
			}
		}
		after = page.NextAfterDeviceId
		if after == "" {
			return nil
		}
	}
}

func publishRoutes(ctx context.Context, userID int64, notification *mqttpb.Notification, routes []*userpb.DeviceRoute, delivered map[string]bool) error {
	if len(routes) == 0 {
		return nil
	}
	nodes, err := names.NewClient("").Discover(ctx, &nspb.DiscoverRequest{Service: "mqtt"})
	if err != nil {
		return err
	}
	addresses := make(map[string]string)
	for _, n := range nodes.Nodes {
		addresses[n.NodeId] = n.Address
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
