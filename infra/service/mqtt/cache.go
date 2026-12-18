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
var writeDevices = valkey.NewLuaScript(`
for i = 2, #ARGV, 2 do
    local old = redis.call('HGET', KEYS[1], ARGV[i])
    if not old or string.sub(old,1,38) <= string.sub(ARGV[i+1],1,38) then
        redis.call('HSET', KEYS[1], ARGV[i], ARGV[i+1])
    end
end
if ARGV[1] == 'full' then redis.call('HSET', KEYS[1], 'complete', '1') end
return redis.call('EXPIRE', KEYS[1], 90)
`)

func (s *databaseStore) cacheDevice(d *model.Device) {
	if s.cache != nil {
		s.cacheDevices(d.UserId, []*pb.Device{publicDevice(d)}, false)
	}
}

func (s *databaseStore) cacheDevices(user int64, devices []*pb.Device, full bool) {
	if s.cache == nil {
		return
	}
	args := []string{"partial"}
	if full {
		args[0] = "full"
	}
	for _, d := range devices {
		data, err := proto.Marshal(d)
		if err != nil {
			return
		}
		args = append(args, d.DeviceId, fmt.Sprintf("%019d%019d", d.PresenceVersion, d.KeyVersion)+string(data))
	}
	// Cache updates follow a successful commit, even if its caller has gone.
	ctx, cancel := context.WithTimeout(context.Background(), cacheTimeout)
	defer cancel()
	key := deviceCacheKey(user)
	if err := writeDevices.Exec(ctx, s.cache, []string{key}, args).Error(); err != nil {
		_ = s.cache.Do(ctx, s.cache.B().Del().Key(key).Build()).Error()
	}
}

func cachedDevice(value string, user int64, id string) *pb.Device {
	var d pb.Device
	if len(value) <= 38 || proto.Unmarshal([]byte(value[38:]), &d) != nil || d.UserId != user || d.DeviceId != id {
		return nil
	}
	return &d
}

func (s *databaseStore) device(ctx context.Context, user int64, id string) (*pb.Device, error) {
	if s.cache != nil {
		read, cancel := context.WithTimeout(ctx, cacheTimeout)
		v, err := s.cache.Do(read, s.cache.B().Hget().Key(deviceCacheKey(user)).Field(id).Build()).ToString()
		cancel()
		if d := cachedDevice(v, user, id); err == nil && d != nil {
			return d, nil
		}
	}
	d, err := deviceByID(ctx, s.orm, id)
	if err != nil {
		return nil, err
	}
	if err := requireOwner(d, user); err != nil {
		return nil, err
	}
	s.cacheDevice(d)
	return publicDevice(d), nil
}

func (s *databaseStore) cachedList(ctx context.Context, user int64, after string) ([]*pb.Device, bool) {
	read, cancel := context.WithTimeout(ctx, cacheTimeout)
	defer cancel()
	values, err := s.cache.Do(read, s.cache.B().Hgetall().Key(deviceCacheKey(user)).Build()).AsStrMap()
	if err != nil || values["complete"] != "1" {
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
			return rows, nil
		}
	}
	// Bound cache fills. Accounts above the maximum page size keep using
	// keyset pagination without ever treating a partial page as a full list.
	n := count + 1
	if s.cache != nil && req.AfterDeviceId == "" {
		n = 201
	}
	var rows []model.Device
	err := s.orm.Select(ctx, &rows, db.Query{Where: []db.Where{eq("user_id", req.UserId), {Column: "device_id", Comparison: db.Greater, Value: req.AfterDeviceId}}, Order: []db.Order{{Column: "device_id"}}, Limit: limit(n)})
	if err != nil {
		return nil, err
	}
	devices := make([]*pb.Device, len(rows))
	for i := range rows {
		devices[i] = publicDevice(&rows[i])
	}
	s.cacheDevices(req.UserId, devices, req.AfterDeviceId == "" && len(rows) < int(n))
	return devices, nil
}
