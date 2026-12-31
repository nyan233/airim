package call

import (
	"context"
	"crypto/sha256"
	"fmt"
	"regexp"
	"strings"

	"github.com/nyan233/airim/service/call/client/pb"
	"google.golang.org/protobuf/proto"
)

var requestID = regexp.MustCompile("^[a-zA-Z0-9_.-]{16,80}$")
var callID = regexp.MustCompile("^[0-9a-f]{32}$")

func (s *Server) Invite(ctx context.Context, req *pb.InviteRequest) (*pb.CallResponse, error) {
	a, err := identity(ctx)
	if err != nil {
		return nil, err
	}
	if req.GetPeerId() <= 0 || req.PeerId == a.uid || !requestID.MatchString(req.RequestId) {
		return nil, invalid()
	}
	if err = s.allowed(ctx, a.uid, req.PeerId); err != nil {
		return nil, err
	}
	digest := sha256.Sum256([]byte(fmt.Sprintf("%d/%s/%s", a.uid, a.device, req.RequestId)))
	id := fmt.Sprintf("%x", digest[:16])
	now := s.now().UnixMilli()
	start := &pb.Stored{Origin: a.device, RetryAt: now + 2000, Call: &pb.Call{
		RecoverySupported: req.RecoverySupported,
		CallId:            id, CallerId: a.uid, CalleeId: req.PeerId, Video: req.Video, Phase: pb.Phase_RINGING,
		CreatedAtMs: now, ExpiresAtMs: now + ringMs, Version: 1, Generation: 1,
	}}
	v, changed, err := s.mutate(ctx, id, start, nil)
	if err != nil {
		return nil, err
	}
	if changed && v.Call.Phase == pb.Phase_RINGING {
		s.notify(ctx, v, "call.invite", nil, 0)
	}
	return s.response(ctx, a, v, nil)
}

func isOrigin(a actor, v *pb.Stored) bool { return a.uid == v.Call.CallerId && a.device == v.Origin }
func isWinner(a actor, v *pb.Stored) bool { return a.uid == v.Call.CalleeId && a.device == v.Winner }
func active(c *pb.Call) bool              { return c.Phase == pb.Phase_CONNECTED || c.Phase == pb.Phase_CONNECTING }

func (s *Server) Accept(ctx context.Context, req *pb.ActionRequest) (*pb.CallResponse, error) {
	return s.action(ctx, req, "accept")
}
func (s *Server) Reject(ctx context.Context, req *pb.ActionRequest) (*pb.CallResponse, error) {
	return s.action(ctx, req, "reject")
}
func (s *Server) Hangup(ctx context.Context, req *pb.ActionRequest) (*pb.CallResponse, error) {
	return s.action(ctx, req, "hangup")
}

func (s *Server) action(ctx context.Context, req *pb.ActionRequest, op string) (*pb.CallResponse, error) {
	a, err := identity(ctx)
	if err != nil {
		return nil, err
	}
	if !callID.MatchString(req.GetCallId()) {
		return nil, invalid()
	}
	v, changed, err := s.mutate(ctx, req.CallId, nil, func(v *pb.Stored, now int64) (bool, error) {
		c := v.Call
		if !isOrigin(a, v) && a.uid != c.CalleeId {
			return false, forbidden()
		}
		if c.Phase == pb.Phase_ENDED {
			return false, nil
		}
		switch op {
		case "accept":
			if a.uid != c.CalleeId {
				return false, forbidden()
			}
			if isWinner(a, v) {
				return false, nil
			}
			if c.Phase != pb.Phase_RINGING {
				return false, conflict()
			}
			v.Winner = a.device
			c.RecoverySupported = c.RecoverySupported && req.RecoverySupported
			v.RetryAt = 0
			c.Phase = pb.Phase_CONNECTING
			c.ExpiresAtMs = now + setupMs
			c.Version++
		case "reject":
			if a.uid != c.CalleeId {
				return false, forbidden()
			}
			if c.Phase != pb.Phase_RINGING {
				return false, conflict()
			}
			finish(v, now, pb.Reason_DECLINED)
		case "hangup":
			if !isOrigin(a, v) && !isWinner(a, v) {
				return false, forbidden()
			}
			r := pb.Reason_CANCELLED
			if c.ConnectedAtMs != 0 {
				r = pb.Reason_COMPLETED
			} else if c.Phase == pb.Phase_CONNECTING {
				r = pb.Reason_FAILED
			}
			finish(v, now, r)
		}
		return true, nil
	})
	if err != nil {
		return nil, err
	}
	if changed && v.Call.Phase == pb.Phase_CONNECTING {
		s.notify(ctx, v, "call.accepted", nil, 0)
	}
	return s.response(ctx, a, v, nil)
}

func (s *Server) response(ctx context.Context, a actor, v *pb.Stored, sync *pb.SyncRequest) (*pb.CallResponse, error) {
	c := v.Call
	if !isOrigin(a, v) && a.uid != c.CalleeId {
		return nil, forbidden()
	}
	update := &pb.Update{Call: c, AnsweredElsewhere: a.uid == c.CalleeId && v.Winner != "" && !isWinner(a, v)}
	out := &pb.CallResponse{Update: update}
	if !active(c) || update.AnsweredElsewhere {
		return out, nil
	}
	if sync != nil {
		update.PeerTracks = v.CallerTracks
		signals := v.Outbound
		if isOrigin(a, v) {
			update.PeerTracks = v.CalleeTracks
			signals = v.Inbound
		}
		for _, sig := range signals {
			if sync.Generation != c.Generation || sig.Seq > sync.AfterSeq {
				update.Signals = append(update.Signals, sig)
			}
		}
	}
	if sync != nil || c.Phase == pb.Phase_CONNECTING {
		out.IceServers = s.ice(ctx, a, c)
	}
	return out, nil
}

func (s *Server) Sync(ctx context.Context, req *pb.SyncRequest) (*pb.CallResponse, error) {
	a, err := identity(ctx)
	if err != nil {
		return nil, err
	}
	id := req.GetCallId()
	if id == "" {
		id, err = s.get(ctx, busy(a.uid))
		if err != nil {
			return nil, err
		}
		if id == "" || strings.HasPrefix(id, "gv:") {
			return &pb.CallResponse{}, nil
		}
	} else if !callID.MatchString(id) {
		return nil, invalid()
	}
	becameConnected, recoveryChanged, videoStalled := false, false, false
	v, changed, err := s.mutate(ctx, id, nil, func(v *pb.Stored, now int64) (bool, error) {
		becameConnected, recoveryChanged, videoStalled = false, false, false
		c := v.Call
		if c.Phase == pb.Phase_RINGING && a.uid == c.CalleeId && req.GetRinging() && req.CallId == id && v.RetryAt != 0 {
			v.RetryAt = 0
			return true, nil
		}
		if !active(c) || req.GetCallId() != id || req.GetGeneration() != c.Generation {
			return false, nil
		}
		if !isOrigin(a, v) && !isWinner(a, v) {
			if req.Connected || req.RequestRecovery != "" || req.ReadyFor != "" || req.CancelRecovery != "" {
				return false, forbidden()
			}
			return false, nil
		}
		var recoveryErr error
		recoveryChanged, recoveryErr = applyRecovery(v, req, isOrigin(a, v), now)
		if recoveryErr != nil {
			return false, recoveryErr
		}
		trackChange := false
		if req.Tracks != nil {
			dest := &v.CalleeTracks
			if isOrigin(a, v) {
				dest = &v.CallerTracks
			}
			if !proto.Equal(*dest, req.Tracks) {
				videoStalled = c.Video && c.RecoverySupported && req.Tracks.VideoStalled && !(*dest).GetVideoStalled()
				*dest = req.Tracks
				trackChange = true
			}
		}
		if !req.Connected {
			return trackChange || recoveryChanged, nil
		}
		if len(v.Outbound) == 0 || len(v.Inbound) == 0 {
			return false, conflict()
		}
		if isOrigin(a, v) {
			v.CallerSeen = now
		} else if isWinner(a, v) {
			v.CalleeSeen = now
		} else {
			return false, forbidden()
		}
		if v.CallerSeen != 0 && v.CalleeSeen != 0 {
			if c.Phase != pb.Phase_CONNECTED {
				becameConnected = true
				c.Phase = pb.Phase_CONNECTED
				c.Version++
				if c.ConnectedAtMs == 0 {
					c.ConnectedAtMs = now
				} else {
					v.RecoveredAt = now
					v.RecoveryStarted = 0
				}
			}
			// One surviving client cannot keep a dead peer's slot alive.
			c.ExpiresAtMs = min(v.CallerSeen, v.CalleeSeen) + liveMs
		}
		return true, nil
	})
	if err != nil {
		return nil, err
	}
	if req.GetCallId() == "" && !isOrigin(a, v) && !isWinner(a, v) && !(v.Call.Phase == pb.Phase_RINGING && a.uid == v.Call.CalleeId) {
		return &pb.CallResponse{}, nil
	}
	if changed && becameConnected && v.Call.Phase == pb.Phase_CONNECTED {
		s.notify(ctx, v, "call.connected", nil, 0)
	} else if changed && recoveryChanged && v.Call.Phase == pb.Phase_CONNECTED {
		s.notify(ctx, v, "call.recovery", nil, 0)
	} else if changed && videoStalled && v.Call.Phase == pb.Phase_CONNECTED {
		s.notify(ctx, v, "call.video_stalled", nil, a.uid)
	}
	return s.response(ctx, a, v, req)
}

func validSignal(sig *pb.Signal) bool {
	if sig.GetRebuild() && sig.GetKind() != pb.SignalKind_OFFER {
		return false
	}
	if sig.GetGeneration() == 0 || sig.Seq == 0 || sig.Seq > 64 || proto.Size(sig) > 48<<10 {
		return false
	}
	switch sig.Kind {
	case pb.SignalKind_OFFER, pb.SignalKind_ANSWER:
		return sig.Seq == 1 && sig.Sdp != "" && len(sig.Candidates) == 0 && !sig.Complete
	case pb.SignalKind_ICE:
		if sig.Sdp != "" || sig.Seq == 1 || len(sig.Candidates) > 32 || len(sig.Candidates) == 0 && !sig.Complete {
			return false
		}
		for _, ice := range sig.Candidates {
			if ice.GetCandidate() == "" || len(ice.Candidate) > 2048 || len(ice.Mid) > 128 || ice.Index < 0 {
				return false
			}
		}
		return true
	}
	return false
}

func (s *Server) Signal(ctx context.Context, req *pb.SignalRequest) (*pb.CallResponse, error) {
	a, err := identity(ctx)
	if err != nil {
		return nil, err
	}
	sig := req.GetSignal()
	if !callID.MatchString(req.GetCallId()) || !validSignal(sig) {
		return nil, invalid()
	}
	v, changed, err := s.mutate(ctx, req.CallId, nil, func(v *pb.Stored, now int64) (bool, error) {
		c := v.Call
		if !isOrigin(a, v) && !isWinner(a, v) {
			return false, forbidden()
		}
		if !active(c) {
			return false, conflict()
		}
		fromCaller := isOrigin(a, v)
		if sig.Kind == pb.SignalKind_OFFER && !fromCaller || sig.Kind == pb.SignalKind_ANSWER && (fromCaller || len(v.Outbound) == 0) {
			return false, invalid()
		}
		if sig.Rebuild && (!c.RecoverySupported || c.ConnectedAtMs == 0) {
			return false, invalid()
		}
		if sig.Kind == pb.SignalKind_OFFER && sig.Generation == c.Generation+1 {
			if c.Phase == pb.Phase_CONNECTED {
				if c.RecoverySupported && (!c.RecoveryReady || c.RecoveryId == "") {
					return false, conflict()
				}
				v.RecoveryStarted = now
				c.ExpiresAtMs = now + setupMs
			} else if !sig.Rebuild || c.Rebuilt || v.RecoveryStarted == 0 || now-v.RecoveryStarted < 8000 {
				return false, conflict()
			}
			clearRecovery(v)
			c.Rebuilt = sig.Rebuild
			c.Generation++
			c.Version++
			c.Phase = pb.Phase_CONNECTING
			v.CallerTracks, v.CalleeTracks = nil, nil
			v.Outbound = nil
			v.Inbound = nil
			v.CallerSeen = 0
			v.CalleeSeen = 0
		}
		if sig.Generation != c.Generation {
			return false, conflict()
		}
		side := &v.Outbound
		if !fromCaller {
			side = &v.Inbound
		}
		n := len(*side)
		if int(sig.Seq) <= n {
			if proto.Equal((*side)[sig.Seq-1], sig) {
				return false, nil
			}
			return false, conflict()
		}
		if int(sig.Seq) != n+1 || n > 0 && (*side)[n-1].Complete {
			return false, failure(pb.ErrorCode_CALL_SIGNAL_ORDER, "signal sequence gap or closed")
		}
		*side = append(*side, sig)
		if proto.Size(v) > 192<<10 {
			return false, invalid()
		}
		return true, nil
	})
	if err != nil {
		return nil, err
	}
	if changed && active(v.Call) {
		s.notify(ctx, v, "call.signal", sig, a.uid)
	}
	return s.response(ctx, a, v, nil)
}
