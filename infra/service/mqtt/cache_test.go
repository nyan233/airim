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
	"github.com/valkey-io/valkey-go"
)

func configureTestValkey(t *testing.T) {
	t.Helper()
	addr := os.Getenv("AIRIM_SESSION_TEST_VALKEY_ADDR")
	if addr == "" {
		t.Skip("set AIRIM_SESSION_TEST_VALKEY_ADDR to an isolated Valkey instance")
	}
	t.Setenv("AIRIM_SESSION_VALKEY_ADDR", addr)
	if password, ok := os.LookupEnv("AIRIM_SESSION_TEST_VALKEY_PASSWORD"); ok {
		t.Setenv("AIRIM_SESSION_VALKEY_PASSWORD", password)
	}
}

func openTestValkey(t *testing.T) valkey.Client {
	t.Helper()
	configureTestValkey(t)
	c, err := session.Open()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(c.Close)
	return c
}

func TestValkeyDeviceRoutes(t *testing.T) {
	c := openTestValkey(t)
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

func TestValkeyConnectNonce(t *testing.T) {
	a := &databaseStore{cache: openTestValkey(t)}
	b := &databaseStore{cache: openTestValkey(t)}
	id, err := randomHex("d_")
	if err != nil {
		t.Fatal(err)
	}
	ctx := t.Context()
	d := &model.Device{DeviceId: id, KeyVersion: 1}
	nonce := strings.Repeat("a", 32)
	// A client clock five minutes ahead requires the full ten-minute window.
	timestamp := time.Now().Unix() + 300
	results := make(chan error, 2)
	for _, s := range []*databaseStore{a, b} {
		go func() { results <- s.claimNonce(ctx, d, nonce, timestamp) }()
	}
	first, second := <-results, <-results
	if first != nil {
		first, second = second, first
	}
	if first != nil || resultStatus(second).Code != int32(pb.ErrorCode_MQTT_REPLAY) {
		t.Fatalf("expected one success and one replay, got %v and %v", first, second)
	}
	key := "airim:mqtt:nonce:" + id + ":1:" + nonce
	if expires, err := a.cache.Do(ctx, a.cache.B().Expiretime().Key(key).Build()).AsInt64(); err != nil || expires != timestamp+301 {
		t.Fatalf("nonce expiry = %d, want %d: %v", expires, timestamp+301, err)
	}
	d.KeyVersion++
	if err := b.claimNonce(ctx, d, nonce, timestamp); err != nil {
		t.Fatal("nonce leaked across key versions", err)
	}
	if err := a.claimNonce(ctx, d, nonce, timestamp-1); resultStatus(err).Code != int32(pb.ErrorCode_MQTT_REPLAY) {
		t.Fatal("changing timestamp bypassed nonce check", err)
	}
	canceled, cancel := context.WithCancel(ctx)
	cancel()
	err = a.claimNonce(canceled, d, strings.Repeat("b", 32), timestamp)
	if resultStatus(err).Code != int32(pb.ErrorCode_MQTT_BUSY) {
		t.Fatal("failed Valkey write must reject CONNECT", err)
	}
}
