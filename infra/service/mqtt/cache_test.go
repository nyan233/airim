package main

import (
	"bytes"
	"context"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/service/mqtt/client/model"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/infra/session"
)

func TestValkeyDeviceRoutes(t *testing.T) {
	addr := os.Getenv("AIRIM_SESSION_TEST_VALKEY_ADDR")
	if addr == "" {
		t.Skip("set AIRIM_SESSION_TEST_VALKEY_ADDR to an isolated Valkey instance")
	}
	t.Setenv("AIRIM_SESSION_VALKEY_ADDR", addr)
	if password, ok := os.LookupEnv("AIRIM_SESSION_TEST_VALKEY_PASSWORD"); ok {
		t.Setenv("AIRIM_SESSION_VALKEY_PASSWORD", password)
	}
	c, err := session.Open()
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	ctx := t.Context()
	user := time.Now().UnixNano()
	key := deviceCacheKey(user)
	defer func() { c.Do(context.Background(), c.B().Del().Key(key).Build()) }()
	s := &databaseStore{cache: c} // A cache hit must not need an ORM.
	d := &model.Device{UserId: user, DeviceId: "d_" + strings.Repeat("1", 32), DeviceKey: bytes.Repeat([]byte{42}, 32), Status: int32(pb.DeviceStatus_DEVICE_ACTIVE), KeyVersion: 1, Online: true, NodeId: "B", ConnectionId: "new", PresenceVersion: 2}
	s.cacheDevice(d)
	if _, ok := s.cachedList(ctx, user, ""); ok {
		t.Fatal("one update cannot establish the full device list")
	}
	second := publicDevice(d)
	second.DeviceId = "d_" + strings.Repeat("2", 32)
	stale := publicDevice(d)
	stale.NodeId, stale.ConnectionId, stale.PresenceVersion = "A", "old", 1
	s.cacheDevices(user, []*pb.Device{second, stale}, true)
	res, err := s.list(ctx, &pb.ListDevicesRequest{UserId: user}, 100)
	if err != nil || len(res) != 2 || res[0].ConnectionId != "new" || res[1].DeviceId != second.DeviceId {
		t.Fatalf("out-of-order fill: %v %v", res, err)
	}
	if page, ok := s.cachedList(ctx, user, d.DeviceId); !ok || len(page) != 1 || page[0].DeviceId != second.DeviceId {
		t.Fatal("bad cursor")
	}
	raw, err := c.Do(ctx, c.B().Hget().Key(key).Field(d.DeviceId).Build()).AsBytes()
	if err != nil || bytes.Contains(raw, d.DeviceKey) {
		t.Fatal("missing or unsafe device entry")
	}
	if ttl, err := c.Do(ctx, c.B().Pttl().Key(key).Build()).AsInt64(); err != nil || ttl < 85000 || ttl > 90000 {
		t.Fatalf("TTL %d, %v", ttl, err)
	}
	d.Online, d.PresenceVersion = false, 3
	s.cacheDevice(d)
	d.Status, d.KeyVersion = int32(pb.DeviceStatus_DEVICE_REVOKED), 2
	s.cacheDevice(d)
	d.Status, d.KeyVersion = int32(pb.DeviceStatus_DEVICE_ACTIVE), 1
	s.cacheDevice(d)
	offline := false
	got, err := s.list(ctx, &pb.ListDevicesRequest{UserId: user, Online: &offline}, 100)
	if err != nil || len(got) != 1 || got[0].Online || got[0].Status != pb.DeviceStatus_DEVICE_REVOKED {
		t.Fatalf("lost revocation: %v %v", got, err)
	}
	if cachedDevice(string(raw), user+1, d.DeviceId) != nil || cachedDevice(string(raw), user, second.DeviceId) != nil {
		t.Fatal("cache identity mismatch accepted")
	}
}
