package call

import (
	"context"
	"errors"
	"strconv"

	"github.com/nyan233/airim/service/call/client/pb"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

const (
	dueKey     = "airim:{call}:due"
	activeKey  = "airim:{call}:active"
	directKey  = "airim:{call}:direct"
	relayedKey = "airim:{call}:relayed"
	ringMs     = 30_000
	setupMs    = 20_000
	liveMs     = 60_000
)

func key(id string) string { return "airim:{call}:session:" + id }
func num(n int64) string   { return strconv.FormatInt(n, 10) }
func busy(id int64) string { return "airim:{call}:busy:" + num(id) }
func (s *Server) get(ctx context.Context, k string) (string, error) {
	v, err := s.kv.Do(ctx, s.kv.B().Get().Key(k).Build()).ToString()
	if valkey.IsValkeyNil(err) {
		return "", nil
	}
	return v, err
}

// A single standalone Valkey owns both user slots and the call. Compare the
// complete old snapshot so a heartbeat can never overwrite a concurrent answer.
// Finalization only releases slots still owned by this call.
var saveCall = valkey.NewLuaScript(`
local old=redis.call("GET",KEYS[1]) or ""
if old~=ARGV[1] then return 0 end
local a=redis.call("GET",KEYS[2])
local b=redis.call("GET",KEYS[3])
if ARGV[5]=="live" then
 if old=="" then
  if a then return 2 end
  if b then return 3 end
 elseif a~=ARGV[3] or b~=ARGV[3] then return 0 end
 redis.call("SET",KEYS[2],ARGV[3],"PX",ARGV[4])
 redis.call("SET",KEYS[3],ARGV[3],"PX",ARGV[4])
else
 if a==ARGV[3] then redis.call("DEL",KEYS[2]) end
 if b==ARGV[3] then redis.call("DEL",KEYS[3]) end
end
redis.call("SET",KEYS[1],ARGV[2],"PX",ARGV[4]+60000)
redis.call("ZADD",KEYS[4],ARGV[6],ARGV[3])
for i=5,7 do
 if ARGV[7]~="" and (i==5 or tonumber(ARGV[7])==i) then
  redis.call("ZADD",KEYS[i],ARGV[8],ARGV[3])
 else
  redis.call("ZREM",KEYS[i],ARGV[3])
 end
end
return 1
`)

var callCounts = valkey.NewLuaScript(`
local counts={}
for i,k in ipairs(KEYS) do
 redis.call("ZREMRANGEBYSCORE",k,"-inf",ARGV[1])
 counts[i]=redis.call("ZCARD",k)
end
return counts`)

func callPath(v *pb.Stored) string {
	if !active(v.Call) || v.Call.ConnectedAtMs == 0 {
		return ""
	}
	if v.CallerTracks.GetRelayed() || v.CalleeTracks.GetRelayed() {
		return "7"
	}
	if v.CallerTracks != nil && v.CalleeTracks != nil && v.CallerTracks.Relayed != nil && v.CalleeTracks.Relayed != nil {
		return "6"
	}
	return "5"
}

type change func(*pb.Stored, int64) (bool, error)

// apply is side-effect free. Only the winner publishes, after committing.
func (s *Server) mutate(ctx context.Context, id string, initial *pb.Stored, apply change) (*pb.Stored, bool, error) {
	for range 12 {
		raw, err := s.get(ctx, key(id))
		if err != nil {
			return nil, false, err
		}
		now := s.now().UnixMilli()
		v := new(pb.Stored)
		if raw == "" {
			if initial == nil {
				return nil, false, failure(pb.ErrorCode_CALL_NOT_FOUND, "call expired")
			}
			v = proto.CloneOf(initial)
		} else {
			if err = proto.Unmarshal([]byte(raw), v); err != nil {
				return nil, false, err
			}
			if initial != nil {
				if v.Call.CalleeId != initial.Call.CalleeId || v.Call.Video != initial.Call.Video {
					return nil, false, conflict()
				}
				return v, false, nil
			}
			if v.Call.Phase != pb.Phase_ENDED && now >= v.Call.ExpiresAtMs {
				finish(v, now, timeoutReason(v.Call))
			} else {
				write, err := apply(v, now)
				if err != nil {
					return nil, false, err
				}
				if !write {
					return v, false, nil
				}
			}
		}
		c := v.Call
		data, err := proto.Marshal(v)
		if err != nil {
			return nil, false, err
		}
		ttl := max(1000, c.ExpiresAtMs-now+1000)
		mode := "live"
		due := c.ExpiresAtMs
		if v.RetryAt != 0 {
			due = min(due, v.RetryAt)
		}
		if c.Phase == pb.Phase_ENDED {
			mode = "end"
			ttl = 0
			due = now
		}
		code, err := saveCall.Exec(ctx, s.kv, []string{key(id), busy(c.CallerId), busy(c.CalleeId), dueKey, activeKey, directKey, relayedKey}, []string{raw, string(data), id, num(ttl), mode, num(due), callPath(v), num(c.ExpiresAtMs)}).AsInt64()
		if err != nil {
			return nil, false, err
		}
		switch code {
		case 0:
			continue
		case 2:
			return nil, false, failure(pb.ErrorCode_CALL_BUSY, "already on a call")
		case 3:
			initial = proto.CloneOf(v)
			finish(initial, now, pb.Reason_BUSY)
			continue
		case 1:
			if c.Phase == pb.Phase_ENDED && c.Reason != pb.Reason_BUSY {
				s.notify(ctx, v, "call.ended", nil, 0)
			}
			return v, true, nil
		}
	}
	return nil, false, errors.New("concurrent call updates")
}

func timeoutReason(c *pb.Call) pb.Reason {
	if c.Phase == pb.Phase_RINGING {
		return pb.Reason_MISSED
	}
	if c.ConnectedAtMs != 0 {
		return pb.Reason_COMPLETED
	}
	return pb.Reason_FAILED
}
func finish(v *pb.Stored, now int64, r pb.Reason) {
	c := v.Call
	c.Phase = pb.Phase_ENDED
	c.Reason = r
	c.EndedAtMs = now
	c.ExpiresAtMs = now + 60_000
	c.Version++
	v.Outbound = nil
	v.Inbound = nil
	clearRecovery(v)
	v.CallerTracks, v.CalleeTracks = nil, nil
	v.RetryAt = 0
}
