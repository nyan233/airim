package main

import (
	"context"
	"fmt"
	"sort"
	"strconv"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/service/mqtt/client/model"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

// Hash fields hold public devices only. A single socket update doesn't imply
// that we know the user's other devices. Only a full DB read sets "complete".
const cacheTimeout = 200 * time.Millisecond

func deviceCacheKey(user int64) string {
	return "airim:mqtt:devices:v1:" + strconv.FormatInt(user, 10)
}

// Compare zero-padded int64s as strings (Lua numbers lose precision).
// A late offline callback or slow cache fill cannot replace a newer route.
const writeDevicesScript = `
for i = 2, #ARGV, 2 do
    local old = redis.call('HGET', KEYS[1], ARGV[i])
    if not old or string.sub(old,1,38) <= string.sub(ARGV[i+1],1,38) then
        redis.call('HSET', KEYS[1], ARGV[i], ARGV[i+1])
    end
end
if ARGV[1] == 'full' then redis.call('HSET', KEYS[1], 'complete', '1') end
return redis.call('EXPIRE', KEYS[1], 90)
`

var writeDevices = valkey.NewLuaScript(writeDevicesScript)

// Pipeline one EVAL per key without a SCRIPT LOAD round trip per batch.
var writeBatch = valkey.NewLuaScriptNoSha(writeDevicesScript)

func (s *databaseStore) cacheDevice(d *model.Device) {
	if s.cache != nil {
		s.cacheDevices(d.UserId, []*pb.Device{publicDevice(d)}, false)
	}
}

func (s *databaseStore) cacheDevices(user int64, devices []*pb.Device, full bool) {
	if s.cache == nil {
		return
	}
	args := deviceArgs(devices, full)
	if args == nil {
		return
	}
	// Cache updates follow a successful commit, even if its caller has gone.
	ctx, cancel := context.WithTimeout(context.Background(), cacheTimeout)
	defer cancel()
	key := deviceCacheKey(user)
	if err := writeDevices.Exec(ctx, s.cache, []string{key}, args).Error(); err != nil {
		_ = s.cache.Do(ctx, s.cache.B().Del().Key(key).Build()).Error()
	}
}

func deviceArgs(devices []*pb.Device, full bool) []string {
	args := []string{"partial"}
	if full {
		args[0] = "full"
	}
	for _, d := range devices {
		data, err := proto.Marshal(d)
		if err != nil {
			return nil
		}
		args = append(args, d.DeviceId, fmt.Sprintf("%019d%019d", d.PresenceVersion, d.KeyVersion)+string(data))
	}
	return args
}

func cachedDevice(value string, user int64, id string) *pb.Device {
	var d pb.Device
	if len(value) <= 38 || proto.Unmarshal([]byte(value[38:]), &d) != nil || d.UserId != user || d.DeviceId != id {
		return nil
	}
	return &d
}

func (s *databaseStore) cachedList(ctx context.Context, user int64, after string) ([]*pb.Device, bool) {
	read, cancel := context.WithTimeout(ctx, cacheTimeout)
	defer cancel()
	values, err := s.cache.Do(read, s.cache.B().Hgetall().Key(deviceCacheKey(user)).Build()).AsStrMap()
	if err != nil {
		return nil, false
	}
	return decodeList(values, user, after)
}

func decodeList(values map[string]string, user int64, after string) ([]*pb.Device, bool) {
	if values["complete"] != "1" {
		return nil, false
	}
	delete(values, "complete")
	rows := make([]*pb.Device, 0, len(values))
	for id, v := range values {
		if id <= after {
			continue
		}
		d := cachedDevice(v, user, id)
		if d == nil {
			return nil, false
		}
		rows = append(rows, d)
	}
	sort.Slice(rows, func(i, j int) bool { return rows[i].DeviceId < rows[j].DeviceId })
	return rows, true
}

func (s *databaseStore) list(ctx context.Context, req *pb.ListDevicesRequest, count uint32) ([]*pb.Device, error) {
	if s.cache != nil && !req.Refresh {
		if rows, ok := s.cachedList(ctx, req.UserId, req.AfterDeviceId); ok {
			return filterOnline(rows, req.Online), nil
		}
	}
	// Bound cache fills. Accounts above the maximum page size keep using
	// keyset pagination without ever treating a partial page as a full list.
	n := count + 1
	if s.cache != nil && req.AfterDeviceId == "" && req.Online == nil {
		n = 201
	}
	var rows []model.Device
	where := []db.Where{eq("user_id", req.UserId), {Column: "device_id", Comparison: db.Greater, Value: req.AfterDeviceId}}
	if req.Online != nil {
		where = append(where, eq("online", *req.Online))
	}
	err := s.orm.Select(ctx, &rows, db.Query{Where: where, Order: []db.Order{{Column: "device_id"}}, Limit: limit(n)})
	if err != nil {
		return nil, err
	}
	devices := make([]*pb.Device, len(rows))
	for i := range rows {
		devices[i] = publicDevice(&rows[i])
	}
	if req.Online == nil {
		s.cacheDevices(req.UserId, devices, req.AfterDeviceId == "" && len(rows) < int(n))
	}
	return devices, nil
}
