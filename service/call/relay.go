package call

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha1"
	"encoding/base64"
	"errors"
	"fmt"
	"math"
	"regexp"
	"time"

	"github.com/nyan233/airim/infra/config"
	"github.com/nyan233/airim/infra/rpc"
	metakv "github.com/nyan233/airim/infra/service/metakv/client"
	meta "github.com/nyan233/airim/infra/service/metakv/client/pb"
	client "github.com/nyan233/airim/service/call/client"
	"github.com/nyan233/airim/service/call/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

const relayKey = "config/call/relay_policy"
const nodesKey = "airim:{call}:relay-nodes"

var nodeName = regexp.MustCompile("^[A-Za-z0-9_.-]{1,64}$")

type relayStore interface {
	Get(context.Context, *meta.GetRequest) (*meta.GetResponse, error)
	Put(context.Context, *meta.PutRequest) (*meta.WriteResponse, error)
}
type relayControl struct {
	store    relayStore
	config   *config.Config[*pb.RelayPolicy]
	agentKey []byte
}

func defaults() *pb.RelayPolicy {
	return &pb.RelayPolicy{Enabled: true, CredentialSeconds: 600, GrantsPerMinute: 12, UserQuota: 6, TotalQuota: 32}
}

func validatePolicy(p *pb.RelayPolicy) error {
	if p == nil || p.CredentialSeconds < 120 || p.CredentialSeconds > 7200 || p.GrantsPerMinute < 1 || p.GrantsPerMinute > 600 ||
		p.UserQuota < 1 || p.TotalQuota < p.UserQuota || p.TotalQuota > 65535 || p.SessionKbps > 1000000 || p.CapacityKbps > 10000000 ||
		(p.CapacityKbps != 0 && (p.SessionKbps == 0 || p.SessionKbps > p.CapacityKbps)) {
		return errors.New("invalid relay quota, credential lifetime or bandwidth")
	}
	return nil
}
func openRelayControl(ctx context.Context) (*relayControl, error) {
	key, err := client.RelayAgentKey()
	if err != nil {
		return nil, err
	}
	watch, err := config.NewJsonConfig[*pb.RelayPolicy](ctx, "call", "relay_policy", config.Options[*pb.RelayPolicy]{Validate: validatePolicy})
	if err != nil {
		return nil, err
	}
	return &relayControl{store: metakv.NewClient(""), config: watch, agentKey: key}, nil
}

func (s *Server) policy() (*pb.RelayPolicy, uint64) {
	if s.relay != nil && s.relay.config != nil {
		v := s.relay.config.Load()
		if v.Present {
			return v.Value, v.Version
		}
		return defaults(), v.Version
	}
	return defaults(), 0
}

// Read the authoritative version for editors even while the local watcher
// still has the previous snapshot. Each runtime keeps its last valid snapshot.
func (s *Server) ManageRelay(ctx context.Context, req *pb.RelayRequest) (*pb.RelayResponse, error) {
	id, ok := rpc.IdentityFromContext(ctx)
	if !ok || id.Type != "admin" || id.Key == "" {
		return nil, forbidden()
	}
	state := &pb.RelayState{Configured: len(s.turn) > 0}
	if req.Policy != nil {
		if validatePolicy(req.Policy) != nil || req.ExpectedVersion == nil || *req.ExpectedVersion == math.MaxUint64 {
			return nil, invalid()
		}
		version := *req.ExpectedVersion + 1
		data, err := jjs.Marshal(req.Policy)
		if err != nil {
			return nil, err
		}
		result, err := s.relay.store.Put(ctx, &meta.PutRequest{Key: relayKey, Value: data, Version: &version})
		if err != nil {
			return nil, err
		}
		if result.Conflict {
			return nil, conflict()
		}
		state.Version = result.Version
		state.Policy = req.Policy
	} else {
		current, err := s.relay.store.Get(ctx, &meta.GetRequest{Key: relayKey})
		if err != nil {
			return nil, err
		}
		state.Version = current.Version
		state.Policy = defaults()
		if current.Exists {
			state.Policy = new(pb.RelayPolicy)
			if jjs.Unmarshal(current.Value, state.Policy) != nil || validatePolicy(state.Policy) != nil {
				return nil, invalid()
			}
		}
	}
	return &pb.RelayResponse{State: state}, nil
}

var recordNode = valkey.NewLuaScript(`
redis.call("ZREMRANGEBYSCORE", KEYS[1], "-inf",ARGV[1])
redis.call("ZADD",KEYS[1],ARGV[2],KEYS[2])
redis.call("SET",KEYS[2],ARGV[3],"EX",120)
return 1`)

func (s *Server) recordRelayNode(ctx context.Context, n *pb.RelayNode) error {
	n.ObservedAtMs = s.now().UnixMilli()
	data, err := proto.Marshal(n)
	if err != nil {
		return err
	}
	return recordNode.Exec(ctx, s.kv, []string{nodesKey, nodesKey + ":" + n.Name}, []string{num(n.ObservedAtMs - 120000), num(n.ObservedAtMs), string(data)}).Error()
}

func (s *Server) PollRelay(ctx context.Context, r *pb.RelayReport) (*pb.RelayResponse, error) {
	now := s.now().Unix()
	if s.relay == nil || len(s.relay.agentKey) < 32 || r.Node == nil || !nodeName.MatchString(r.Node.Name) ||
		r.Timestamp < now-30 || r.Timestamp > now+30 || len(r.Signature) != 32 ||
		!hmac.Equal(r.Signature, client.SignRelayReport(s.relay.agentKey, r.Node, r.Timestamp)) {
		return nil, forbidden()
	}
	switch r.Node.State {
	case "starting", "applying", "applied", "failed", "unmanaged":
	default:
		return nil, invalid()
	}
	n := proto.CloneOf(r.Node)
	n.Name = "turn/" + n.Name
	// Reserve time for returning the policy even if telemetry storage stalls.
	reportCtx, cancel := context.WithTimeout(ctx, time.Second)
	defer cancel()
	if err := s.recordRelayNode(reportCtx, n); err != nil {
		s.stats.reportErrors.Add(1)
	}
	p, v := s.policy()
	return &pb.RelayResponse{State: &pb.RelayState{Policy: p, Version: v}}, nil
}

// A user has at most one active call. Reuse the same per-leg grant across
// retries, heartbeat Sync and ICE restarts. Only a new grant consumes quota.
// The opaque identity stays stable across refreshes within a single call.
var relayGrant = valkey.NewLuaScript(`
if redis.call("GET",KEYS[1])~=ARGV[1] then return nil end
local value=redis.call("GET",KEYS[2])
if value and redis.call("PTTL",KEYS[2])>60000 then return value end
for i=3,4 do
 if tonumber(redis.call("GET",KEYS[i]) or "0")>=tonumber(ARGV[2]) then return nil end
end
for i=3,4 do
 if redis.call("INCR",KEYS[i])==1 then redis.call("EXPIRE",KEYS[i],60) end
end
local name=redis.call("GET",KEYS[5]) or ARGV[3]
redis.call("SET",KEYS[5],name,"EX",tonumber(ARGV[4])+120)
local grant=ARGV[5]..":"..name
redis.call("SET",KEYS[2],grant,"EX",ARGV[4])
return grant`)

func (s *Server) ice(ctx context.Context, a actor, c *pb.Call) []*pb.IceServer {
	var out []*pb.IceServer
	if len(s.stun) > 0 {
		out = append(out, &pb.IceServer{Urls: s.stun})
	}
	policy, _ := s.policy()
	if len(s.turn) == 0 || !policy.Enabled {
		return out
	}
	scope := "airim:{call}:relay:" + num(a.uid)
	leg := scope + ":" + c.CallId
	name, err := relayGrant.Exec(ctx, s.kv, []string{busy(a.uid), leg, scope + ":grants", scope + ":device:" + a.device, leg + ":identity"},
		[]string{c.CallId, num(int64(policy.GrantsPerMinute)), rand.Text(), num(int64(policy.CredentialSeconds)), num(s.now().Unix() + int64(policy.CredentialSeconds))}).ToString()
	// Quota exhaustion must not interrupt direct calls or leak a secret.
	if err != nil {
		return out
	}
	var expiry int64
	if _, err = fmt.Sscanf(name, "%d:", &expiry); err != nil || expiry <= s.now().Unix() {
		return out
	}
	mac := hmac.New(sha1.New, []byte(s.secret))
	mac.Write([]byte(name))
	return append(out, &pb.IceServer{Urls: s.turn, Username: name, Credential: base64.StdEncoding.EncodeToString(mac.Sum(nil)), ExpiresAtMs: expiry * 1000})
}
