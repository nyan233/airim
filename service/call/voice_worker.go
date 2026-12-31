package call

import (
	"context"
	"log"
	"slices"
	"sync"
	"time"

	lk "github.com/livekit/protocol/livekit"
	"github.com/nyan233/airim/service/call/client/pb"
	gp "github.com/nyan233/airim/service/group/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

// Claim a short, recoverable polling interval. A failed node leaves the room
// available to other replicas. Heartbeats never postpone a scheduled scan.
var claimVoice = valkey.NewLuaScript(`
local ids=redis.call("ZRANGEBYSCORE",KEYS[1],"-inf",ARGV[1],"LIMIT",0,16)
for _,id in ipairs(ids) do redis.call("ZADD",KEYS[1],ARGV[2],id) end
return ids
`)

func (s *Server) runVoice(ctx context.Context) {
	timer := time.NewTicker(500 * time.Millisecond)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		now := s.now().UnixMilli()
		ids, err := claimVoice.Exec(ctx, s.kv, []string{voiceDue}, []string{num(now), num(now + 2500)}).AsStrSlice()
		if err != nil {
			log.Print("group voice schedule unavailable")
			continue
		}
		var jobs sync.WaitGroup
		for _, gid := range ids {
			jobs.Go(func() {
				job, cancel := context.WithTimeout(ctx, 4*time.Second)
				defer cancel()
				if err := s.reconcileVoice(job, gid); err != nil {
					log.Print("group voice reconciliation pending")
				}
			})
		}
		jobs.Wait()
	}
}

var finishVoice = valkey.NewLuaScript(`
if (redis.call("GET",KEYS[1]) or "")~=ARGV[1] then return 0 end
if ARGV[3]~="" then redis.call("SET",KEYS[3],ARGV[3],"EX",86400) end
redis.call("DEL",KEYS[1])
redis.call("ZREM",KEYS[2],ARGV[2])
return 1
`)

func (s *Server) finalizeVoice(ctx context.Context, st *pb.VoiceState) error {
	r := st.Room
	if err := s.voice.remove(ctx, r, ""); err != nil {
		return err
	}
	cur, raw, err := s.readVoice(ctx, r.GroupId)
	if err != nil || cur.GetRoom().GetCallId() != r.CallId || cur.Room.EndedAtMs == 0 {
		return err
	}
	// Keep one expiring, silent duration. Do not persist a participant list,
	// introduce unread items or expose it to a later membership incarnation.
	var summary []byte
	if r.ConnectedAtMs != 0 {
		summary, err = proto.Marshal(&pb.VoiceState{GroupRevision: st.GroupRevision, Room: &pb.GroupVoice{GroupId: r.GroupId, CallId: r.CallId, ConnectedAtMs: r.ConnectedAtMs, EndedAtMs: r.EndedAtMs}})
		if err != nil {
			return err
		}
	}
	k := voiceKey(r.GroupId)
	finished, err := finishVoice.Exec(ctx, s.kv, []string{k, voiceDue, k + ":last"}, []string{raw, r.GroupId, string(summary)}).AsInt64()
	if err != nil || finished == 0 {
		return err
	}
	var hints []user.Hint
	for uid, until := range cur.Reminders {
		if until > s.now().UnixMilli() {
			hints = append(hints, voiceReminder(cur.Room, uid, "clear"))
		}
	}
	if len(hints) > 0 {
		s.publish(ctx, hints)
	}
	return nil
}
func (s *Server) lastVoice(ctx context.Context, gid string, revision int64, out *pb.GroupVoiceResponse) {
	raw, err := s.get(ctx, voiceKey(gid)+":last")
	st := new(pb.VoiceState)
	if err == nil && raw != "" && proto.Unmarshal([]byte(raw), st) == nil && revision <= st.GroupRevision {
		out.LastCall = st.Room
	}
}

func (s *Server) reconcileVoice(ctx context.Context, gid string) error {
	st, _, err := s.readVoice(ctx, gid)
	if err != nil {
		return err
	}
	if st == nil {
		k := voiceKey(gid)
		return finishVoice.Exec(ctx, s.kv, []string{k, voiceDue, k + ":last"}, []string{"", gid, ""}).Error()
	}
	r := st.Room
	if r.EndedAtMs != 0 {
		return s.finalizeVoice(ctx, st)
	}
	admin, err := s.voice.admin(ctx, r, false)
	if err != nil {
		return err
	}
	list, err := s.voice.api.ListParticipants(admin, &lk.ListParticipantsRequest{Room: roomName(r)})
	if err != nil && !absent(err) {
		return err
	}
	present := map[string]*lk.ParticipantInfo{}
	for _, p := range list.GetParticipants() {
		present[p.Identity] = p
	}
	// Only act on identities present in the original snapshot. A member who
	// leaves and rejoins mid-scan gets a fresh SFU identity.
	access := make([]*gp.AccessResponse, len(r.Members))
	var jobs sync.WaitGroup
	slots := make(chan struct{}, 8)
	for i, m := range r.Members {
		slots <- struct{}{}
		jobs.Go(func() {
			defer func() { <-slots }()
			// Fail closed on a permission outage.
			access[i], _ = s.voice.check(ctx, gid, m.UserId)
		})
	}
	jobs.Wait()
	for _, id := range st.Evicted {
		if err = s.voice.remove(ctx, r, id); err != nil {
			return err
		}
	}
	next, err := s.changeVoice(ctx, gid, func(cur *pb.VoiceState, now int64) (*pb.VoiceState, error) {
		if cur.GetRoom().GetCallId() != r.CallId || cur.Room.EndedAtMs != 0 {
			return nil, nil
		}
		cur.Evicted = slices.DeleteFunc(cur.Evicted, func(id string) bool { return slices.Contains(st.Evicted, id) })
		connected := 0
		for i, before := range r.Members {
			m := member(cur, before.UserId)
			if m == nil || m.Identity != before.Identity {
				continue
			}
			p := present[m.Identity]
			seat := cur.Seats[m.UserId]
			a := access[i]
			if seat.ExpiresAtMs <= now || a == nil || a.Self.JoinedRevision != seat.JoinedRevision || cur.AloneSinceMs > 0 && now-cur.AloneSinceMs >= 120000 {
				evict(cur, m.UserId, now)
				continue
			}
			if !a.CanSend {
				m.Mic = false
			}
			m.Connected = p != nil && p.State == lk.ParticipantInfo_ACTIVE
			if m.Connected {
				connected++
			}
		}
		if connected >= 2 && cur.Room.ConnectedAtMs == 0 {
			cur.Room.ConnectedAtMs = now
		}
		return cur, nil
	})
	if err != nil || next.GetRoom().GetCallId() != r.CallId {
		return err
	}
	if next.Room.EndedAtMs != 0 {
		return s.finalizeVoice(ctx, next)
	}
	for _, m := range next.Room.Members {
		p := present[m.Identity]
		delete(present, m.Identity)
		if p != nil && p.GetPermission().GetCanPublish() && !m.Mic {
			if err = s.voice.mic(ctx, r, m.Identity, false); err != nil {
				return err
			}
		}
	}
	// A signal request may have passed admission before a concurrent leave
	// and reached LiveKit after RemoveParticipant returned NotFound. Remove
	// any such late connection against the latest committed roster. Fresh
	// seats always have a new identity. An empty identity means DeleteRoom.
	for _, id := range next.Evicted {
		present[id] = nil
	}
	delete(present, "")
	for id := range present {
		if err = s.voice.remove(ctx, r, id); err != nil {
			return err
		}
	}
	return nil
}
