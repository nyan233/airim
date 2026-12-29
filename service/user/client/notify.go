package client

import (
	"context"
	"errors"
	"fmt"
	"sync"

	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mp "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

type ActiveSessions interface {
	ListActiveSessionDevices(context.Context, *userpb.ActiveSessionDevicesRequest) (*userpb.ActiveSessionDevicesResponse, error)
}

// Hint is one user's notification. Dispatch runs in the caller (e.g. Message).
// No notification payloads are sent to User for session filtering.
type Hint struct {
	// OnlyDevice restricts a test to a single installation. Report opts into
	// authoritative route reads and reports only active, logged-in devices.
	OnlyDevice   string
	Report       func(device string, online bool)
	UserID       int64
	Notification *mp.Notification
	// An explicit nil suppresses delivery. Unlisted devices use Notification.
	ByDevice map[string]*mp.Notification
	// Prepare runs only after both the route and the login were checked.
	// It may customize an eligible device's notification, never add a target.
	Prepare func(device string, base *mp.Notification) *mp.Notification
}

func (h Hint) forDevice(id string) *mp.Notification {
	if h.OnlyDevice != "" && h.OnlyDevice != id {
		return nil
	}
	if n, ok := h.ByDevice[id]; ok {
		return n
	}
	return h.Notification
}

func PublishHint(ctx context.Context, broker *mqtt.Client, sessions ActiveSessions, userID int64, notification *mp.Notification) error {
	return PublishHints(ctx, broker, sessions, []Hint{{UserID: userID, Notification: notification}})[0]
}

type routeStore interface {
	BatchListDevices(context.Context, *mp.BatchListDevicesRequest) (*mp.BatchListDevicesResponse, error)
	DisconnectDevice(context.Context, *mp.DeviceRequest) (*mp.DeviceResponse, error)
}

type dispatcher struct {
	routes   routeStore
	sessions ActiveSessions
	discover func(context.Context, string) ([]rpc.Node, error)
	publish  func(context.Context, string, *mp.BatchPublishRequest) (*mp.BatchPublishResponse, error)
}

// PublishHints returns one result per input. Resolve a batch once, group by
// broker, and retry only individual failed destinations, at most once.
func PublishHints(ctx context.Context, broker *mqtt.Client, sessions ActiveSessions, hints []Hint) []error {
	d := dispatcher{routes: broker, sessions: sessions, discover: rpc.Discover,
		publish: func(ctx context.Context, addr string, req *mp.BatchPublishRequest) (*mp.BatchPublishResponse, error) {
			return mqtt.NewClient(addr).BatchPublish(ctx, req)
		}}
	return d.dispatch(ctx, hints)
}

const batchLimit = 100

type destination struct {
	index  int
	device string
}

type retrySet map[destination]string // a nonempty value is a confirmed missing connection ID

func (d *dispatcher) dispatch(ctx context.Context, hints []Hint) []error {
	result := make([]error, len(hints))
	var retry retrySet
	for attempt := 0; attempt < 2; attempt++ {
		// Keep all events for a user, even when several share a destination.
		users := make(map[int64][]int)
		if attempt == 0 {
			for i, h := range hints {
				users[h.UserID] = append(users[h.UserID], i)
			}
		} else {
			seen := make(map[int]bool)
			for k := range retry {
				if !seen[k.index] {
					u := hints[k.index].UserID
					users[u] = append(users[u], k.index)
					seen[k.index] = true
				}
			}
		}
		if len(users) == 0 {
			break
		}
		if retry != nil {
			// Only the addressed broker can confirm an absent generation.
			// A compare-and-set on the old ID cannot disconnect its replacement.
			repaired := make(map[string]bool)
			for k, cid := range retry {
				if cid == "" || cid == refreshOffline || repaired[k.device] {
					continue
				}
				repaired[k.device] = true
				_, err := d.routes.DisconnectDevice(ctx, &mp.DeviceRequest{UserId: hints[k.index].UserID, DeviceId: k.device, ConnectionId: cid})
				if err != nil && !isMoved(err) {
					result[k.index] = errors.Join(result[k.index], err)
				}
			}
		}
		groups, err := d.resolve(ctx, hints, users, retry)
		var nodes []rpc.Node
		if err == nil && len(groups) > 0 {
			nodes, err = d.discover(ctx, "mqtt")
		}
		if err != nil {
			for _, indices := range users {
				for _, i := range indices {
					result[i] = errors.Join(result[i], err)
				}
			}
			break
		}
		addresses := make(map[string]string, len(nodes))
		for _, n := range nodes {
			addresses[n.ID] = n.Address
		}
		// A group owns its response. Merge results after all node calls finish.
		var wg sync.WaitGroup
		for node, calls := range groups {
			send := func() {
				for _, call := range calls {
					if addresses[node] == "" {
						call.err = rpc.ErrNoNodes
						continue
					}
					call.response, call.err = d.publish(ctx, addresses[node], call.request)
				}
			}
			if len(groups) == 1 {
				send()
			} else {
				wg.Go(send)
			}
		}
		wg.Wait()
		retry = make(retrySet)
		for _, calls := range groups {
			for _, call := range calls {
				call.hints = hints
				call.collect(result, retry, attempt == 0 && ctx.Err() == nil)
			}
		}
		if len(retry) == 0 {
			break
		}
	}
	return result
}

// This signal requires a refresh but must not disconnect any socket.
const refreshOffline = "\x00"

type nodeCall struct {
	hints    []Hint
	request  *mp.BatchPublishRequest
	indices  []int
	count    int
	response *mp.BatchPublishResponse
	err      error
}
type nodeGroups map[string][]*nodeCall

func (g nodeGroups) add(index int, notification *mp.Notification, r *mp.Device) {
	calls := g[r.NodeId]
	if len(calls) == 0 || calls[len(calls)-1].count == batchLimit {
		calls = append(calls, &nodeCall{request: &mp.BatchPublishRequest{NodeId: r.NodeId}})
		g[r.NodeId] = calls
	}
	c := calls[len(calls)-1]
	n := len(c.indices)
	if n == 0 || c.indices[n-1] != index || c.request.Items[n-1].Notification != notification {
		c.indices = append(c.indices, index)
		c.request.Items = append(c.request.Items, &mp.PublishRequest{UserId: r.UserId, Notification: notification})
	}
	item := c.request.Items[len(c.request.Items)-1]
	item.Targets = append(item.Targets, &mp.PublishTarget{DeviceId: r.DeviceId, ConnectionId: r.ConnectionId})
	c.count++
}

func (d *dispatcher) resolve(ctx context.Context, hints []Hint, users map[int64][]int, retry retrySet) (nodeGroups, error) {
	target := func(i int, device string) *mp.Notification {
		if _, ok := retry[destination{i, device}]; retry != nil && !ok {
			return nil
		}
		return hints[i].forDevice(device)
	}
	online := true
	req := &mp.BatchListDevicesRequest{Online: &online, Limit: batchLimit, Refresh: retry != nil}
	for u, indices := range users {
		for _, i := range indices {
			if hints[i].Report != nil {
				req.Online = nil
				req.Refresh = true
				break
			}
		}
		req.UserIds = append(req.UserIds, u)
	}
	groups := make(nodeGroups)
	// A later missing page or incomplete login lookup invalidates the query.
	// Report offline destinations only after the entire resolution succeeds.
	var offline []destination
	for len(req.UserIds) > 0 {
		pages, err := d.routes.BatchListDevices(ctx, req)
		if err != nil {
			return nil, err
		}
		next := make(map[int64]string)
		var candidates []*mp.Device
		for _, u := range req.UserIds {
			page := pages.GetUsers()[u]
			if page == nil {
				return nil, errors.New("missing MQTT device page")
			}
			if after := page.NextAfterDeviceId; after != "" {
				if after <= req.AfterDeviceIds[u] {
					return nil, errors.New("invalid MQTT cursor")
				}
				next[u] = after
			}
			for _, r := range page.Devices {
				if r.GetUserId() != u || r.DeviceId == "" {
					return nil, errors.New("invalid MQTT device owner")
				}
				if (!r.Online && req.Online != nil) || r.Status != mp.DeviceStatus_DEVICE_ACTIVE {
					continue
				}
				for _, i := range users[u] {
					if target(i, r.DeviceId) == nil {
						continue
					}
					if r.Online && (r.NodeId == "" || r.ConnectionId == "") {
						return nil, errors.New("incomplete MQTT device route")
					}
					candidates = append(candidates, r)
					break
				}
			}
		}
		for len(candidates) > 0 {
			count := min(batchLimit, len(candidates))
			chunk := candidates[:count]
			candidates = candidates[count:]
			ids := make([]string, count)
			for i, r := range chunk {
				ids[i] = r.DeviceId
			}
			active, err := d.sessions.ListActiveSessionDevices(ctx, &userpb.ActiveSessionDevicesRequest{DeviceIds: ids})
			if err != nil {
				return nil, err
			}
			allowed := make(map[string]bool, len(active.DeviceIds))
			for _, id := range active.DeviceIds {
				allowed[id] = true
			}
			for _, r := range chunk {
				if !allowed[r.DeviceId] {
					continue
				}
				for _, i := range users[r.UserId] {
					if notification := target(i, r.DeviceId); notification != nil {
						if !r.Online {
							if hints[i].Report != nil {
								if retry != nil && retry[destination{i, r.DeviceId}] == "" {
									return nil, errors.New("MQTT publish outcome unknown")
								}
								offline = append(offline, destination{i, r.DeviceId})
							}
							continue
						}
						if prepare := hints[i].Prepare; prepare != nil {
							notification = prepare(r.DeviceId, notification)
							if notification == nil {
								continue
							}
						}
						groups.add(i, notification, r)
					}
				}
			}
		}
		req.UserIds = nil
		req.AfterDeviceIds = next
		for u := range next {
			req.UserIds = append(req.UserIds, u)
		}
	}
	for _, d := range offline {
		hints[d.index].Report(d.device, false)
	}
	return groups, nil
}

func isMoved(err error) bool {
	var remote *rpc.RemoteError
	return errors.As(err, &remote) && remote.Source == "mqtt" && remote.Code == int32(mp.ErrorCode_MQTT_VERSION_CONFLICT)
}

func (c *nodeCall) collect(result []error, retry retrySet, first bool) {
	if c.err != nil {
		var remote *rpc.RemoteError
		refresh := first && (!errors.As(c.err, &remote) || isMoved(c.err))
		for j, item := range c.request.Items {
			i := c.indices[j]
			if refresh {
				// A timeout or a missing address cannot prove that a socket is dead.
				for _, target := range item.Targets {
					retry[destination{i, target.DeviceId}] = ""
				}
			} else if !errors.Is(c.err, rpc.ErrNoNodes) || (i < len(c.hints) && c.hints[i].Report != nil) {
				result[i] = errors.Join(result[i], c.err)
			}
		}
		return
	}
	if len(c.response.GetItems()) != len(c.request.Items) {
		for _, i := range c.indices {
			result[i] = errors.New("incomplete MQTT batch response")
		}
		return
	}
	for j, res := range c.response.Items {
		i := c.indices[j]
		item := c.request.Items[j]
		if res.GetStatus() == nil {
			result[i] = errors.New("missing MQTT publish status")
			continue
		}
		if err := res.RPCError(); err != nil {
			result[i] = errors.Join(result[i], err)
			continue
		}
		if len(res.Results) != len(item.Targets) {
			result[i] = errors.New("incomplete MQTT publish results")
			continue
		}
		for k, r := range res.Results {
			target := item.Targets[k]
			if r.GetDeviceId() != target.DeviceId || r.GetStatus() == nil {
				result[i] = errors.New("invalid MQTT target status")
				continue
			}
			if i < len(c.hints) && c.hints[i].Report != nil {
				if r.Status.Code == 0 {
					c.hints[i].Report(r.DeviceId, true)
					continue
				}
				if r.Status.Source == "mqtt" && r.Status.Code == int32(mp.ErrorCode_MQTT_OFFLINE) {
					if first {
						retry[destination{i, r.DeviceId}] = refreshOffline
					} else {
						result[i] = errors.Join(result[i], errors.New("MQTT route still changing"))
					}
					continue
				}
			}
			if err := r.HintError(); err != nil {
				if first && isMoved(err) {
					retry[destination{i, r.DeviceId}] = target.ConnectionId
				} else {
					result[i] = errors.Join(result[i], fmt.Errorf("MQTT device publish: %w", err))
				}
			}
		}
	}
}
