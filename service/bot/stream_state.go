package bot

import (
	"context"
	"strconv"
	"time"

	"github.com/nyan233/airim/service/bot/client/pb"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

// All checks run against one snapshot in the shared, single-node Valkey.
// No database lookup can recreate a lost or retired capability.
const checkRoute = `
local function authorized()
    local k=KEYS[1]
    if redis.call('HGET',k,'token')~=ARGV[1] then return 'denied' end
    if redis.call('HGET',k,'owner')~=ARGV[2] or
       (ARGV[3]~='' and redis.call('HGET',k,'bot')~=ARGV[3]) then return 'auth' end
    for j=1,3 do
        local guard=redis.call('HGET',k,'g'..j)
        if not guard or redis.call('GET',guard)~=redis.call('HGET',k,'v'..j) then return 'denied' end
    end
end
`

// The grant itself owns its streams. A different grant (including one for a
// different user) can never advance them. A retry preserves the original tail.
var attachStream = valkey.NewLuaScript(checkRoute + `
local err=authorized()
if err then return err end
local k=KEYS[1]
if redis.call('HSETNX',k,'id:'..ARGV[4],ARGV[5])==1 then
    redis.call('HSET',k,'last:'..ARGV[4],'0')
    if ARGV[6]~='' then
        redis.call('HSET',k,'ref:'..ARGV[4],ARGV[6])
        redis.call('ZADD',KEYS[2],redis.call('HGET',k,'expires'),ARGV[6])
    end
end
return 'ok'`)

var acquireStream = valkey.NewLuaScript(checkRoute + `
local err=authorized()
if err then return {err} end
local k=KEYS[1]
local route=redis.call('HGET',k,'route')
if ARGV[4]=='' then return {'ok',route} end
local id=redis.call('HGET',k,'id:'..ARGV[4])
if not id then return {'denied'} end
local last=redis.call('HGET',k,'last:'..ARGV[4])
if last=='end' then return {'ended',route,id} end
if not redis.call('SET',KEYS[2],ARGV[5],'NX','PX',ARGV[6]) then return {'busy'} end
return {'ok',route,id,last}`)

// Only this attempt can release its lease. Check the grant a second time:
// a delayed RPC must not advance or recreate a new user's stream.
var releaseStream = valkey.NewLuaScript(checkRoute + `
if redis.call('GET',KEYS[2])~=ARGV[5] then return 'busy' end
redis.call('DEL',KEYS[2])
local err=authorized()
if err then return err end
local k=KEYS[1]
local field='last:'..ARGV[4]
local last=redis.call('HGET',k,field)
if not last then return 'denied' end
if ARGV[6]=='end' then
    local ref=redis.call('HGET',k,'ref:'..ARGV[4])
    if ref then redis.call('ZREM',KEYS[3],ref) end
    redis.call('HDEL',k,'ref:'..ARGV[4])
    redis.call('HSET',k,field,'end')
elseif ARGV[6]~='' and tonumber(ARGV[6])>tonumber(last) then
    redis.call('HSET',k,field,ARGV[6])
end
return 'ok'`)

type streamAccess struct {
	key, lock, digest, owner, botID, id, lease string
	route                                      *pb.ReplyRoute
	msgID, last                                int64
	ended                                      bool
}

func (s *Server) accessStream(token, id, hash, bot string) (*streamAccess, error) {
	k, err := s.stateFor(token, id)
	if err != nil {
		return nil, err
	}
	return &streamAccess{key: k, lock: s.stateKey("writer:" + id), digest: digest(token), owner: hash, botID: bot, id: id}, nil
}

func (a *streamAccess) credentials() []string { return []string{a.digest, a.owner, a.botID, a.id} }

func stateResult(result string) error {
	switch result {
	case "ok", "ended":
		return nil
	case "auth":
		return unauthorized()
	case "busy":
		return conflict()
	default:
		return invalidReply()
	}
}

func (s *Server) attach(ctx context.Context, a *streamAccess, d destination, msgID int64) error {
	var ref []byte
	if a.route.ActorId != 0 {
		var err error
		ref, err = proto.Marshal(d.ref(msgID))
		if err != nil {
			return err
		}
	}
	v, err := attachStream.Exec(ctx, s.sessions, []string{a.key, s.dueKey()}, append(a.credentials(), strconv.FormatInt(msgID, 10), string(ref))).ToString()
	if err != nil {
		return err
	}
	return stateResult(v)
}

const streamRPCBudget = 10 * time.Second

// An empty stream ID is a read-only lookup for SendMessage or StartStream.
func (s *Server) acquire(ctx context.Context, a *streamAccess) error {
	if a.id != "" {
		a.lease = random("")
	}
	args := append(a.credentials(), a.lease, strconv.FormatInt((streamRPCBudget+5*time.Second).Milliseconds(), 10))
	keys := []string{a.key, a.lock}
	until := time.Now().Add(3 * time.Second)
	for delay := time.Millisecond; ; delay = min(delay*2, 20*time.Millisecond) {
		v, err := acquireStream.Exec(ctx, s.sessions, keys, args).AsStrSlice()
		if err != nil {
			return err
		}
		if len(v) == 0 {
			return invalidReply()
		}
		if v[0] == "busy" && time.Now().Before(until) {
			select {
			case <-ctx.Done():
				return ctx.Err()
			case <-time.After(delay):
				continue
			}
		}
		if err := stateResult(v[0]); err != nil {
			return err
		}
		a.route = new(pb.ReplyRoute)
		if len(v) < 2 || proto.Unmarshal([]byte(v[1]), a.route) != nil || a.route.ExpiresAtMs <= nowMS() {
			return invalidReply()
		}
		if a.id == "" {
			return nil
		}
		if len(v) < 3 {
			return invalidReply()
		}
		a.msgID, err = strconv.ParseInt(v[2], 10, 64)
		if err != nil || a.msgID <= 0 {
			return invalidReply()
		}
		a.ended = v[0] == "ended"
		if a.ended {
			return nil
		}
		if len(v) != 4 {
			return invalidReply()
		}
		a.last, err = strconv.ParseInt(v[3], 10, 64)
		return err
	}
}

func (s *Server) releaseWriter(ctx context.Context, a *streamAccess, next string) error {
	ctx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 2*time.Second)
	defer cancel()
	v, err := releaseStream.Exec(ctx, s.sessions, []string{a.key, a.lock, s.dueKey()}, append(a.credentials(), a.lease, next)).ToString()
	if err != nil {
		return err
	}
	return stateResult(v)
}

func (s *Server) writer(ctx context.Context, session, token, id string) (*streamAccess, error) {
	hash, bot, err := programIdentity(ctx, session)
	if err != nil {
		return nil, err
	}
	if len(id) != 35 || id[:3] != "st_" {
		return nil, invalid("stream_id required")
	}
	a, err := s.accessStream(token, id, hash, bot)
	if err != nil {
		return nil, err
	}
	if err = s.acquire(ctx, a); err != nil {
		return nil, err
	}
	return a, nil
}
