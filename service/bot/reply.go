package bot

import (
	"context"
	"fmt"
	"log/slog"
	"strconv"
	"strings"
	"time"

	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	msg "github.com/nyan233/airim/service/message/client/pb"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

const replyTTL = 24 * time.Hour

func invalidReply() error {
	return reject(pb.ErrorCode_BOT_FORBIDDEN, "reply token is invalid, expired or superseded")
}

func (s *Server) stateKey(name string) string {
	return "airim:bot:v2:" + s.statePrefix + name
}

// The bot's IM user ID is globally unique and belongs to one merchant.
// The slot is opaque to merchants and shared across all conversations.
func (s *Server) replySlot(botUser, actor int64) string {
	return s.scoped("rt_", botUser, fmt.Sprintf("reply/%d", actor))
}

func (s *Server) replyToken(b *model.Bot, actor int64, event string) string {
	return s.replySlot(b.UserId, actor) + "." + s.scoped("", b.MerchantId, "reply/"+b.Id+"/"+event)
}

func (s *Server) streamID(botUser, peer int64, group string, id int64) string {
	return s.scoped("st_", botUser, fmt.Sprintf("stream/%s/%d", targetKey(peer, group), id))
}

func (s *Server) stateFor(token, id string) (string, error) {
	if token == "" {
		if len(id) != 35 || !strings.HasPrefix(id, "st_") {
			return "", invalidReply()
		}
		return s.stateKey("active:" + id), nil
	}
	slot, secret, ok := strings.Cut(token, ".")
	if !ok || len(slot) != 35 || len(secret) != 32 || !strings.HasPrefix(slot, "rt_") {
		return "", invalidReply()
	}
	return s.stateKey("reply:" + slot), nil
}

func (s *Server) dueKey() string { return s.stateKey("due") }

func newRoute(d destination, actor int64, event string, source, expires int64) *pb.ReplyRoute {
	return &pb.ReplyRoute{MerchantId: d.merchant.Id, BotId: d.bot.Id, BotUserId: d.bot.UserId,
		InstallationId: d.install.Id, ConversationId: d.install.ConversationId, PeerId: d.install.TargetId, GroupId: d.install.GroupId,
		ActorId: actor, EventId: event, SourceMsgId: source, ExpiresAtMs: expires}
}
func routeDestination(r *pb.ReplyRoute) destination {
	return destination{bot: &model.Bot{Id: r.BotId, UserId: r.BotUserId, MerchantId: r.MerchantId},
		merchant: &model.Merchant{Id: r.MerchantId}, install: &model.Installation{Id: r.InstallationId, ConversationId: r.ConversationId, TargetId: r.PeerId, GroupId: r.GroupId}}
}

// Store the minimum permitted revision before committing a permission change.
// A lost revision is a denial, never permission to use an old snapshot.
func epoch(n int64) string { return fmt.Sprintf("%019d", n) }
func (s *Server) merchantGuard(id int64) string {
	return s.stateKey("merchant:" + strconv.FormatInt(id, 10))
}
func (s *Server) botGuard(id string) string     { return s.stateKey("bot:" + id) }
func (s *Server) installGuard(id string) string { return s.stateKey("install:" + id) }

var invalidateVersion = valkey.NewLuaScript(`
local prior=redis.call('GET',KEYS[1])
if not prior or prior<ARGV[1] then redis.call('SET',KEYS[1],ARGV[1],'PX',ARGV[2]) end
return 1`)

func (s *Server) invalidate(ctx context.Context, key string, revision int64) error {
	return invalidateVersion.Exec(ctx, s.sessions, []string{key}, []string{epoch(revision), guardMillis}).Error()
}

var guardMillis = strconv.FormatInt((replyTTL + time.Hour).Milliseconds(), 10)

// A revoked slot keeps only its ordering marker. Late delivery or retry of
// an old message cannot revive it. Decimal int64s are compared as strings.
const retireSlot = `
local function retire(key,due)
    local rank=redis.call('HGET',key,'rank')
    if not rank then return end
    local expires=redis.call('HGET',key,'expires')
    for _,field in ipairs(redis.call('HKEYS',key)) do
        if string.sub(field,1,4)=='ref:' then
            redis.call('ZADD',due,0,redis.call('HGET',key,field))
        end
    end
    redis.call('DEL',key)
    redis.call('HSET',key,'rank',rank,'expires',expires)
    redis.call('PEXPIREAT',key,expires)
end
`

var installRoute = valkey.NewLuaScript(retireSlot + `
local prior=redis.call('HGET',KEYS[1],'rank')
if prior and prior>=ARGV[1] then return 0 end
for j=1,3 do
    local seen=redis.call('GET',KEYS[2+j])
    if seen and seen>ARGV[7+j] then return -1 end
end
retire(KEYS[1],KEYS[2])
for j=1,3 do
    redis.call('SET',KEYS[2+j],ARGV[7+j],'PX',ARGV[11])
    redis.call('HSET',KEYS[1],'g'..j,KEYS[2+j],'v'..j,ARGV[7+j])
end
redis.call('HSET',KEYS[1],'rank',ARGV[1],'expires',ARGV[2],'route',ARGV[3],
    'token',ARGV[4],'owner',ARGV[5],'bot',ARGV[6],'event',ARGV[7])
redis.call('PEXPIREAT',KEYS[1],ARGV[2])
return 1`)

func (s *Server) installRoute(ctx context.Context, d destination, r *pb.ReplyRoute, token, id, rank string) error {
	key, err := s.stateFor(token, id)
	if err != nil {
		return err
	}
	raw, err := proto.Marshal(r)
	if err != nil {
		return err
	}
	keys := []string{key, s.dueKey(), s.merchantGuard(r.MerchantId), s.botGuard(r.BotId), s.installGuard(r.InstallationId)}
	args := []string{rank, strconv.FormatInt(r.ExpiresAtMs, 10), string(raw), digest(token), d.bot.TokenHash, d.bot.Id, r.EventId,
		epoch(d.merchant.Epoch), epoch(d.bot.Epoch), epoch(d.install.Epoch), guardMillis}
	n, err := installRoute.Exec(ctx, s.sessions, keys, args).ToInt64()
	if err != nil {
		return err
	}
	if n < 0 {
		return forbidden()
	}
	return nil
}

func (s *Server) grantReply(ctx context.Context, d destination, v *model.Delivery) error {
	expires := min(v.EventTime, nowMS()) + replyTTL.Milliseconds()
	if expires <= nowMS() {
		return nil
	}
	r := newRoute(d, v.ActorId, v.EventId, v.MsgId, expires)
	return s.installRoute(ctx, d, r, s.replyToken(d.bot, v.ActorId, v.EventId), "", epoch(v.EventTime)+epoch(v.MsgId)+v.RecordKey)
}

var retireReply = valkey.NewLuaScript(retireSlot + `
if ARGV[1]~='' and redis.call('HGET',KEYS[1],'event')~=ARGV[1] then return 0 end
if ARGV[2]~='' then
    local ref=redis.call('HGET',KEYS[1],'ref:'..ARGV[2])
    if not ref then return 0 end
    redis.call('HDEL',KEYS[1],'ref:'..ARGV[2])
    redis.call('ZREM',KEYS[2],ref)
end
retire(KEYS[1],KEYS[2])
return 1`)

func (s *Server) revokeReply(ctx context.Context, botUser, actor int64, event, id string) error {
	key := s.stateKey("reply:" + s.replySlot(botUser, actor))
	return retireReply.Exec(ctx, s.sessions, []string{key, s.dueKey()}, []string{event, id}).Error()
}

// Reserve a batch across replicas. A failed RPC or crashed worker leaves
// the reference due for retry without blocking the next batch.
var claimStaleReplies = valkey.NewLuaScript(`
local refs=redis.call('ZRANGEBYSCORE',KEYS[1],'-inf',ARGV[1],'LIMIT',0,100)
for _,ref in ipairs(refs) do redis.call('ZADD',KEYS[1],ARGV[2],ref) end
return refs`)

// The sorted set contains only the Message reference needed to append an
// end block after a grant expires. It cannot authorize a merchant write.
func (s *Server) finishStaleReplies(ctx context.Context) {
	now := time.Now()
	items, err := claimStaleReplies.Exec(ctx, s.sessions, []string{s.dueKey()}, []string{
		strconv.FormatInt(now.UnixMilli(), 10), strconv.FormatInt(now.Add(time.Minute).UnixMilli(), 10),
	}).AsStrSlice()
	if err != nil {
		slog.WarnContext(ctx, "load stale replies", "error", err)
		return
	}
	for _, raw := range items {
		ref := new(msg.StreamRef)
		if proto.Unmarshal([]byte(raw), ref) == nil {
			call, cancel := context.WithTimeout(ctx, streamRPCBudget)
			_, err = s.messages.FinishStream(call, &msg.FinishStreamRequest{Stream: ref})
			cancel()
			if err != nil {
				slog.WarnContext(ctx, "finish stale reply", "error", err)
				continue
			}
		}
		if err = s.sessions.Do(ctx, s.sessions.B().Zrem().Key(s.dueKey()).Member(raw).Build()).Error(); err != nil {
			slog.WarnContext(ctx, "acknowledge closed reply", "error", err)
		}
	}
}
