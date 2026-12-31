package call

import (
	"context"
	"regexp"

	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/call/client/pb"
	gp "github.com/nyan233/airim/service/group/client/pb"
	user "github.com/nyan233/airim/service/user/client"
)

var voiceGroup = regexp.MustCompile("^g_[a-f0-9]{32}$")

func (s *Server) StartGroupVoice(ctx context.Context, q *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error) {
	return s.voiceAction(ctx, q, "start")
}
func (s *Server) JoinGroupVoice(ctx context.Context, q *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error) {
	return s.voiceAction(ctx, q, "join")
}
func (s *Server) GetGroupVoice(ctx context.Context, q *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error) {
	return s.voiceAction(ctx, q, "get")
}
func (s *Server) SyncGroupVoice(ctx context.Context, q *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error) {
	return s.voiceAction(ctx, q, "sync")
}
func (s *Server) SetGroupVoiceMic(ctx context.Context, q *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error) {
	return s.voiceAction(ctx, q, "setmic")
}
func (s *Server) LeaveGroupVoice(ctx context.Context, q *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error) {
	return s.voiceAction(ctx, q, "leave")
}
func (s *Server) EndGroupVoice(ctx context.Context, q *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error) {
	return s.voiceAction(ctx, q, "end")
}
func (s *Server) RemindGroupVoice(ctx context.Context, q *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error) {
	return s.voiceAction(ctx, q, "remind")
}
func (s *Server) DismissGroupVoice(ctx context.Context, q *pb.GroupVoiceRequest) (*pb.GroupVoiceResponse, error) {
	return s.voiceAction(ctx, q, "dismiss")
}

func voiceMissing() error { return failure(pb.ErrorCode_CALL_NOT_FOUND, "group voice has ended") }

func (s *Server) voiceAction(ctx context.Context, q *pb.GroupVoiceRequest, op string) (*pb.GroupVoiceResponse, error) {
	a, err := identity(ctx)
	if err != nil {
		return nil, err
	}
	if s.voice == nil {
		return nil, failure(pb.ErrorCode_CALL_VOICE_DISABLED, "group voice is not configured")
	}
	gid := q.GetGroupId()
	if !voiceGroup.MatchString(gid) || (op != "get" && op != "start" && !callID.MatchString(q.CallId)) ||
		(op == "start" && q.CallId != "") || (op != "get" && op != "dismiss" && !requestID.MatchString(q.RequestId)) {
		return nil, invalid()
	}
	ac, err := s.voice.check(ctx, gid, a.uid)
	if err != nil {
		return nil, err
	}
	admin := ac.Role == gp.Role_ROLE_OWNER || ac.Role == gp.Role_ROLE_ADMIN
	out := &pb.GroupVoiceResponse{Capacity: voiceCapacity, CanSpeak: ac.CanSend, CanEnd: admin}
	if op == "get" {
		st, _, err := s.readVoice(ctx, gid)
		if err != nil {
			return nil, err
		}
		if st != nil && st.Room.EndedAtMs == 0 {
			out.Room = st.Room
			out.JoinedElsewhere = st.Seats[a.uid] != nil
			out.CanRemind = st.Room.InitiatorId == a.uid && st.Seats[a.uid].GetDevice() == a.device && len(st.Reminders) < 3 && ac.CanSend
			if !out.JoinedElsewhere && st.Reminders[a.uid] > s.now().UnixMilli() {
				out.ReminderUntilMs = st.Reminders[a.uid]
			}
		} else {
			s.lastVoice(ctx, gid, ac.Self.JoinedRevision, out)
		}
		return out, nil
	}
	if (op == "start" || op == "remind" || op == "setmic" && q.Mic) && !ac.CanSend || op == "end" && !admin {
		return nil, forbidden()
	}
	if op == "remind" && (q.TargetId <= 0 || q.TargetId == a.uid) {
		return nil, invalid()
	}
	join := op == "start" || op == "join"
	rev := ac.Self.JoinedRevision
	if op == "start" && s.voice.group != nil {
		info, e := s.voice.group(ctx, &gp.GroupRequest{GroupId: gid})
		if e != nil {
			return nil, e
		}
		rev = info.GetGroup().GetRevision()
	}
	name := ac.Self.Card
	if join && name == "" && s.voice.lookup != nil {
		page, _ := s.voice.lookup(ctx, &gp.LookupRequest{GroupId: gid, UserIds: []int64{a.uid}})
		if len(page.GetMembers()) == 1 {
			name = page.Members[0].Card
		}
	}
	if name == "" {
		name = num(a.uid)
	}
	eligible := op == "remind" && s.mayRemind(ctx, gid, a.uid, q.TargetId)
	var notify, clearInvite bool
	var removed string
	st, err := s.changeVoice(ctx, gid, func(st *pb.VoiceState, now int64) (*pb.VoiceState, error) {
		notify, clearInvite = false, false
		removed = ""
		if st == nil {
			if op == "leave" || op == "end" || op == "dismiss" {
				return nil, nil
			}
			if op != "start" {
				return nil, voiceMissing()
			}
			st = &pb.VoiceState{GroupRevision: rev, Room: &pb.GroupVoice{GroupId: gid, GroupName: ac.GroupName, CallId: voiceID(), InitiatorId: a.uid, StartedAtMs: now}, Seats: make(map[int64]*pb.VoiceSeat), AloneSinceMs: now}
		}
		r := st.Room
		if r.EndedAtMs != 0 || op != "start" && r.CallId != q.CallId {
			if op == "leave" || op == "end" || op == "dismiss" {
				return nil, nil
			}
			return nil, voiceMissing()
		}
		seat := st.Seats[a.uid]
		mine := seat != nil && seat.Device == a.device && seat.RequestId == q.RequestId && seat.JoinedRevision == ac.Self.JoinedRevision
		if op == "dismiss" {
			if st.Reminders[a.uid] == 0 {
				return nil, nil
			}
			clearInvite = st.Reminders[a.uid] > now
			st.Reminders[a.uid] = 0
			return st, nil
		}
		if join {
			if seat != nil {
				if !mine || seat.ExpiresAtMs <= now {
					return nil, failure(pb.ErrorCode_CALL_BUSY, "already on a call")
				}
				if op == "start" && r.InitiatorId != a.uid {
					return nil, conflict()
				}
				return nil, nil
			}
			if op == "start" && len(r.Members) > 0 {
				return nil, conflict()
			}
			if len(r.Members) >= voiceCapacity {
				return nil, failure(pb.ErrorCode_CALL_ROOM_FULL, "group voice is full")
			}
			st.Seats[a.uid] = &pb.VoiceSeat{Device: a.device, RequestId: q.RequestId, JoinedRevision: ac.Self.JoinedRevision, ExpiresAtMs: now + 20000}
			r.Members = append(r.Members, &pb.VoiceMember{UserId: a.uid, Identity: voiceID(), Name: name})
			if len(r.Members) > 1 {
				st.AloneSinceMs = 0
			}
			if st.Reminders[a.uid] != 0 {
				clearInvite = st.Reminders[a.uid] > now
				st.Reminders[a.uid] = 0
			}
			return st, nil
		}
		if !mine || seat.ExpiresAtMs <= now {
			if op == "leave" {
				return nil, nil
			}
			return nil, voiceMissing()
		}
		switch op {
		case "sync":
			if member(st, a.uid).Connected {
				seat.ExpiresAtMs = now + 30000
			}
			if !ac.CanSend {
				member(st, a.uid).Mic = false
			}
		case "setmic":
			member(st, a.uid).Mic = q.Mic
		case "leave":
			removed = member(st, a.uid).Identity
			evict(st, a.uid, now)
		case "end":
			for uid := range st.Seats {
				evict(st, uid, now)
			}
		case "remind":
			if r.InitiatorId != a.uid {
				return nil, forbidden()
			}
			if _, sent := st.Reminders[q.TargetId]; sent {
				return nil, nil
			}
			if len(st.Reminders) >= 3 {
				return nil, conflict()
			}
			st.Reminders[q.TargetId] = 0
			if eligible {
				st.Reminders[q.TargetId] = now + 30000
				notify = true
			}
		default:
			return nil, invalid()
		}
		return st, nil
	})
	if err != nil {
		return nil, err
	}
	if op == "leave" || op == "end" {
		if st != nil && st.Room.EndedAtMs != 0 {
			s.finalizeVoice(ctx, st)
		} else if removed != "" {
			_ = s.voice.remove(ctx, st.Room, removed)
		}
		return out, nil
	}
	if clearInvite {
		s.publish(ctx, []user.Hint{voiceReminder(st.Room, a.uid, "clear")})
	}
	if st == nil || op == "dismiss" {
		return out, nil
	}
	r := st.Room
	out.Room = r
	out.CanRemind = r.InitiatorId == a.uid && len(st.Reminders) < 3 && ac.CanSend
	if join {
		if op == "start" {
			if err = s.voice.create(ctx, r); err != nil {
				_, _ = s.LeaveGroupVoice(ctx, &pb.GroupVoiceRequest{GroupId: gid, CallId: r.CallId, RequestId: q.RequestId})
				return nil, err
			}
		}
		out.Url = s.voice.public
		out.AccessToken, err = s.voice.ticket(member(st, a.uid), r)
	}
	if op == "setmic" {
		m := member(st, a.uid)
		err = s.voice.mic(ctx, r, m.Identity, m.Mic)
		if err != nil && m.Mic {
			_, _ = s.changeVoice(ctx, gid, func(cur *pb.VoiceState, _ int64) (*pb.VoiceState, error) {
				if p := member(cur, a.uid); p != nil && p.Identity == m.Identity {
					p.Mic = false
					return cur, nil
				}
				return nil, nil
			})
		}
	}
	if notify {
		s.publish(ctx, []user.Hint{voiceReminder(r, q.TargetId, "invite")})
	}
	return out, err
}

// Both events prompt devices to read the current invitation. No other
// participant is told which device ignored it or why it disappeared.
func voiceReminder(room *pb.GroupVoice, uid int64, action string) user.Hint {
	return user.Hint{UserID: uid, Notification: &mqtt.Notification{
		EventId:   "gv-" + action + "-" + room.CallId + "-" + num(uid),
		EventType: "call.group_voice", SchemaVersion: 1, Payload: []byte(room.GroupId),
	}}
}

// A reminder is a private, best effort hint. A failed eligibility check never
// reveals a block or a busy device to the initiator.
func (s *Server) mayRemind(ctx context.Context, gid string, from, to int64) bool {
	if _, err := s.voice.check(ctx, gid, to); err != nil {
		return false
	}
	if slot, err := s.get(ctx, busy(to)); err != nil || slot != "" {
		return false
	}
	return s.allowed(ctx, from, to) == nil
}
