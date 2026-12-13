package main

import (
	"context"
	"fmt"
	"net"
	"strconv"
	"time"

	"github.com/valkey-io/valkey-go"
)

type requestLimiter interface {
	take(context.Context, string, string, routeRecord) (time.Duration, error)
}

type valkeyLimiter struct {
	client valkey.Client
}

// Each balance is measured in millionths of a token. Valkey's clock is shared
// by every gateway, and bounded integer arithmetic avoids fractional drift.
// A newer route version clamps the old balance to its new capacity; a gateway
// with a stale catalog cannot overwrite a newer limit already seen by a bucket.
var consumeToken = valkey.NewLuaScript(`
local scale = 1000000
local clock = redis.call("TIME")
local now = tonumber(clock[1]) * scale + tonumber(clock[2])
local state = redis.call("HMGET", KEYS[1], "tokens", "time", "rate", "burst", "version")
local version = ARGV[3]
local rate = tonumber(ARGV[1])
local burst = tonumber(ARGV[2])
local tokens = burst * scale
if state[1] then
  local previous = tonumber(state[2])
  local old_rate = tonumber(state[3])
  local old_capacity = tonumber(state[4]) * scale
  now = math.max(now, previous)
  local elapsed = math.min(now - previous, math.ceil(old_capacity / old_rate))
  tokens = math.min(old_capacity, tonumber(state[1]) + elapsed * old_rate)
  if state[5] > version then
    version = state[5]
    rate = old_rate
    burst = tonumber(state[4])
  end
  tokens = math.min(tokens, burst * scale)
end
local retry = 0
if tokens >= scale then
  tokens = tokens - scale
else
  retry = math.ceil((scale - tokens) / (rate * 1000))
end
redis.call("HSET", KEYS[1], "tokens", tokens, "time", string.format("%.0f", now),
  "rate", rate, "burst", burst, "version", version)
redis.call("PEXPIRE", KEYS[1], math.max(1000, math.ceil(burst * 1000 / rate)))
return retry
`)

func newValkeyLimiter(address, password string) (*valkeyLimiter, error) {
	client, err := valkey.NewClient(valkey.ClientOption{
		InitAddress:       []string{address},
		Password:          password,
		ForceSingleClient: true,
		DisableCache:      true,
		DisableRetry:      true,
		Dialer:            net.Dialer{Timeout: 2 * time.Second},
		ConnWriteTimeout:  2 * time.Second,
	})
	if err != nil {
		return nil, fmt.Errorf("connect to the rate limit store: %w", err)
	}
	return &valkeyLimiter{client: client}, nil
}

func (l *valkeyLimiter) take(ctx context.Context, route, subject string, record routeRecord) (time.Duration, error) {
	ctx, cancel := context.WithTimeout(ctx, 500*time.Millisecond)
	defer cancel()
	limit := record.effective()
	delay, err := consumeToken.Exec(ctx, l.client, []string{"airim:gateway:limit:v1:" + route + ":" + subject}, []string{
		strconv.FormatUint(uint64(limit.Rate), 10),
		strconv.FormatUint(uint64(limit.Burst), 10),
		fmt.Sprintf("%020d", record.Version),
	}).AsInt64()
	if err != nil {
		return 0, fmt.Errorf("consume gateway rate limit token: %w", err)
	}
	return time.Duration(delay) * time.Millisecond, nil
}
