package call

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"slices"

	"github.com/nyan233/airim/service/call/client/pb"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

const voiceDue = "airim:{call}:voice-due"

func voiceKey(gid string) string { return "airim:{call}:voice:" + gid }
func voiceID() string {
	var b [16]byte
	rand.Read(b[:])
	return hex.EncodeToString(b[:])
}
func (s *Server) readVoice(ctx context.Context, gid string) (*pb.VoiceState, string, error) {
	raw, err := s.get(ctx, voiceKey(gid))
	if err != nil || raw == "" {
		return nil, raw, err
	}
	st := new(pb.VoiceState)
	if err = proto.Unmarshal([]byte(raw), st); err != nil {
		return nil, "", err
	}
	if st.Reminders == nil {
		st.Reminders = make(map[int64]int64)
	}
	return st, raw, nil
}
func member(st *pb.VoiceState, uid int64) *pb.VoiceMember {
	for _, m := range st.GetRoom().GetMembers() {
		if m.UserId == uid {
			return m
		}
	}
	return nil
}
func evict(st *pb.VoiceState, uid int64, now int64) {
	r := st.Room
	if m := member(st, uid); m != nil {
		st.Evicted = append(st.Evicted, m.Identity)
		r.Members = slices.DeleteFunc(r.Members, func(m *pb.VoiceMember) bool { return m.UserId == uid })
		delete(st.Seats, uid)
	}
	if len(r.Members) == 1 {
		st.AloneSinceMs = now
	}
	if len(r.Members) == 0 {
		r.EndedAtMs = now
	}
}

// All seats, the room and private-call occupancy live in the same hash slot.
// Compare both the previous snapshot and the exact seat identity. A late
// departure cannot free the slot of a later join, even on the same device.
var saveVoice = valkey.NewLuaScript(`
if (redis.call("GET",KEYS[1]) or "")~=ARGV[1] then return 0 end
if ARGV[6]~="" and redis.call("EXISTS",KEYS[3])==1 then return 3 end
for i=4,#KEYS do
 local prev=ARGV[7+(i-4)*3]
 local next=ARGV[8+(i-4)*3]
 local slot=redis.call("GET",KEYS[i]) or ""
 if next~="" and slot~="" and slot~=prev then return 2 end
end
for i=4,#KEYS do
 local prev=ARGV[7+(i-4)*3]
 local next=ARGV[8+(i-4)*3]
 if next~="" then
  redis.call("SET",KEYS[i],next,"PX",ARGV[9+(i-4)*3])
 elseif redis.call("GET",KEYS[i])==prev then redis.call("DEL",KEYS[i]) end
end
if ARGV[6]~="" then redis.call("SET",KEYS[3],"1","EX",600) end
redis.call("SET",KEYS[1],ARGV[2],"EX",86400)
if ARGV[5]=="1" then
 redis.call("ZADD",KEYS[2],ARGV[3],ARGV[4])
else
 redis.call("ZADD",KEYS[2],"NX",ARGV[3],ARGV[4])
end
return 1
`)

type voiceChange func(*pb.VoiceState, int64) (*pb.VoiceState, error)

func (s *Server) changeVoice(ctx context.Context, gid string, apply voiceChange) (*pb.VoiceState, error) {
	for range 100 {
		st, raw, err := s.readVoice(ctx, gid)
		if err != nil {
			return nil, err
		}
		old := map[int64]string{}
		expires := map[int64]int64{}
		for uid, seat := range st.GetSeats() {
			expires[uid] = seat.ExpiresAtMs
		}
		for _, m := range st.GetRoom().GetMembers() {
			old[m.UserId] = "gv:" + m.Identity
		}
		now := s.now().UnixMilli()
		next, err := apply(st, now)
		if err != nil {
			return nil, err
		}
		if next == nil {
			return st, nil
		}
		r := next.Room
		r.Version++
		data, err := proto.Marshal(next)
		if err != nil {
			return nil, err
		}
		due, urgent := now+2000, "0"
		if r.EndedAtMs != 0 || len(next.Evicted) > 0 {
			due, urgent = now, "1"
		}
		keys := []string{voiceKey(gid), voiceDue, voiceKey(gid)}
		args := []string{raw, string(data), num(due), gid, urgent, ""}
		for _, m := range r.Members {
			seat := next.Seats[m.UserId]
			prev := old[m.UserId]
			if prev == "" {
				keys[2] = "airim:{call}:voice-request:" + num(m.UserId) + ":" + seat.RequestId
				args[5] = "new"
			}
			// Only touch a lease when its owner renews or it is first acquired.
			if prev == "" || seat.ExpiresAtMs != expires[m.UserId] {
				keys = append(keys, busy(m.UserId))
				args = append(args, prev, "gv:"+m.Identity, num(max(1000, seat.ExpiresAtMs-now+5000)))
			}
			delete(old, m.UserId)
		}
		for uid, prev := range old {
			keys = append(keys, busy(uid))
			args = append(args, prev, "", "0")
		}
		code, err := saveVoice.Exec(ctx, s.kv, keys, args).AsInt64()
		if err != nil {
			return nil, err
		}
		switch code {
		case 1:
			return next, nil
		case 2:
			return nil, failure(pb.ErrorCode_CALL_BUSY, "already on a call")
		case 3:
			return nil, conflict()
		}
		if err = ctx.Err(); err != nil {
			return nil, err
		}
	}
	return nil, errors.New("concurrent group voice updates")
}
