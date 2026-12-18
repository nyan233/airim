package main

import (
	"context"
	"slices"
	"sort"

	db "github.com/nyan233/airim/infra/database"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/model"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/valkey-io/valkey-go"
)

func filterOnline(devices []*pb.Device, online *bool) []*pb.Device {
	if online == nil {
		return devices
	}
	return slices.DeleteFunc(devices, func(d *pb.Device) bool { return d.Online != *online })
}

func devicePage(rows []*pb.Device, limit uint32) *pb.DevicePage {
	page := &pb.DevicePage{Devices: rows}
	if len(rows) > int(limit) {
		page.NextAfterDeviceId = rows[limit-1].DeviceId
		page.Devices = rows[:limit]
	}
	return page
}

func (s *Server) BatchListDevices(ctx context.Context, req *pb.BatchListDevicesRequest) (*pb.BatchListDevicesResponse, error) {
	bad := func() (*pb.BatchListDevicesResponse, error) {
		return &pb.BatchListDevicesResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid batch device query"))}, nil
	}
	if len(req.GetUserIds()) == 0 || len(req.UserIds) > 100 || req.Limit > 200 {
		return bad()
	}
	seen := make(map[int64]bool, len(req.UserIds))
	for _, u := range req.UserIds {
		if u <= 0 || seen[u] {
			return bad()
		}
		seen[u] = true
	}
	for u, id := range req.AfterDeviceIds {
		if !seen[u] || (id != "" && !mqttclient.DeviceIDPattern.MatchString(id)) {
			return bad()
		}
	}
	if err := s.available(); err != nil {
		return &pb.BatchListDevicesResponse{Status: resultStatus(err)}, nil
	}
	pages, err := s.store.pages(ctx, req)
	return &pb.BatchListDevicesResponse{Status: resultStatus(err), Users: pages}, nil
}

func (s *databaseStore) pages(ctx context.Context, req *pb.BatchListDevicesRequest) (map[int64]*pb.DevicePage, error) {
	count := req.Limit
	if count == 0 {
		count = 50
	}
	pages := make(map[int64]*pb.DevicePage, len(req.UserIds))
	if s.cache != nil && !req.Refresh {
		cmds := make(valkey.Commands, 0, len(req.UserIds))
		for _, u := range req.UserIds {
			cmds = append(cmds, s.cache.B().Hgetall().Key(deviceCacheKey(u)).Build())
		}
		read, cancel := context.WithTimeout(ctx, cacheTimeout)
		replies := s.cache.DoMulti(read, cmds...)
		cancel()
		for i, r := range replies {
			u := req.UserIds[i]
			if values, err := r.AsStrMap(); err == nil {
				if rows, ok := decodeList(values, u, req.AfterDeviceIds[u]); ok {
					pages[u] = devicePage(filterOnline(rows, req.Online), count)
				}
			}
		}
	}
	var missing []int64
	for _, u := range req.UserIds {
		if pages[u] != nil {
			continue
		}
		if after := req.AfterDeviceIds[u]; after != "" {
			rows, err := s.list(ctx, &pb.ListDevicesRequest{UserId: u, AfterDeviceId: after, Online: req.Online, Refresh: true}, count)
			if err != nil {
				return nil, err
			}
			pages[u] = devicePage(rows, count)
		} else {
			missing = append(missing, u)
		}
	}
	if len(missing) == 0 {
		return pages, nil
	}

	// Most users have a handful of devices. Bound the shared query. If it
	// overflows, page the users independently rather than omit any routes.
	var rows []model.Device
	err := s.orm.Select(ctx, &rows, db.Query{Where: []db.Where{db.In("user_id", missing)}, Limit: limit(201),
		Columns: []string{"user_id", "device_id", "status", "key_version", "online", "connection_id", "node_id", "presence_version", "created_at_ms", "updated_at_ms", "last_seen_at_ms"}})
	if err != nil {
		return nil, err
	}
	if len(rows) == 201 {
		for _, u := range missing {
			devices, err := s.list(ctx, &pb.ListDevicesRequest{UserId: u, Online: req.Online, Refresh: true}, count)
			if err != nil {
				return nil, err
			}
			pages[u] = devicePage(devices, count)
		}
		return pages, nil
	}
	byUser := make(map[int64][]*pb.Device, len(missing))
	for i := range rows {
		u := rows[i].UserId
		byUser[u] = append(byUser[u], publicDevice(&rows[i]))
	}
	var writes []valkey.LuaExec
	for _, u := range missing {
		devices := byUser[u]
		sort.Slice(devices, func(i, j int) bool { return devices[i].DeviceId < devices[j].DeviceId })
		// Cache the complete result before applying the caller's filter or cursor.
		if s.cache != nil {
			if args := deviceArgs(devices, true); args != nil {
				writes = append(writes, valkey.LuaExec{Keys: []string{deviceCacheKey(u)}, Args: args})
			}
		}
		pages[u] = devicePage(filterOnline(devices, req.Online), count)
	}
	if len(writes) > 0 {
		write, cancel := context.WithTimeout(ctx, cacheTimeout)
		defer cancel()
		writeBatch.ExecMulti(write, s.cache, writes...)
	}
	return pages, nil
}

// BatchPublish uses the same in-memory checks and per-device results as Publish.
// A wrong destination is a routing error, never evidence of a dead connection.
func (s *Server) BatchPublish(ctx context.Context, req *pb.BatchPublishRequest) (*pb.BatchPublishResponse, error) {
	if req.GetNodeId() == "" || len(req.GetItems()) == 0 || len(req.Items) > 100 {
		return &pb.BatchPublishResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "invalid publish batch"))}, nil
	}
	if req.NodeId != s.nodeID {
		return &pb.BatchPublishResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_VERSION_CONFLICT, "wrong MQTT node"))}, nil
	}
	total := 0
	for _, item := range req.Items {
		total += len(item.GetTargets())
		if len(item.GetTargets()) == 0 || len(item.GetDeviceIds()) > 0 || total > 100 {
			return &pb.BatchPublishResponse{Status: resultStatus(reject(pb.ErrorCode_MQTT_INVALID_ARGUMENT, "expected up to 100 versioned targets"))}, nil
		}
	}
	res := &pb.BatchPublishResponse{Status: resultStatus(nil), Items: make([]*pb.PublishResponse, 0, len(req.Items))}
	for _, item := range req.Items {
		r, err := s.Publish(ctx, item)
		if err != nil {
			return nil, err
		}
		res.Items = append(res.Items, r)
	}
	return res, nil
}
