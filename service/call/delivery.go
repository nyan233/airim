package call

import (
	"context"
	"errors"
	"fmt"
	"log"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/call/client/pb"
	message "github.com/nyan233/airim/service/message/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"google.golang.org/protobuf/proto"
)

func notifications(v *pb.Stored, kind string, sig *pb.Signal, from int64) []user.Hint {
	c := v.Call
	packet := func(elsewhere bool) *mqtt.Notification {
		u := &pb.Update{Call: c, AnsweredElsewhere: elsewhere}
		id := fmt.Sprintf("%s-%d", c.CallId, c.Version)
		if sig != nil {
			u.Signals = []*pb.Signal{sig}
			id += fmt.Sprintf("-%d-%d-%d", from, sig.Generation, sig.Seq)
		}
		data, _ := proto.Marshal(u)
		return &mqtt.Notification{EventId: id, EventType: kind, SchemaVersion: 1, Payload: data}
	}
	n := packet(false)
	caller := user.Hint{UserID: c.CallerId, ByDevice: map[string]*mqtt.Notification{v.Origin: n}}
	callee := user.Hint{UserID: c.CalleeId, Notification: n}
	if kind == "call.invite" {
		return []user.Hint{callee}
	}
	if v.Winner != "" {
		callee.Notification = nil
		callee.ByDevice = map[string]*mqtt.Notification{v.Winner: n}
		if kind == "call.accepted" {
			callee.Notification = packet(true)
		}
	}
	if sig != nil || kind == "call.video_stalled" {
		if from == c.CallerId {
			return []user.Hint{callee}
		}
		return []user.Hint{caller}
	}
	// Stop all ringing devices even when an acceptance notification was lost.
	if c.Phase == pb.Phase_ENDED {
		callee.Notification = n
	}
	return []user.Hint{caller, callee}
}

func (s *Server) notify(ctx context.Context, v *pb.Stored, kind string, sig *pb.Signal, from int64) {
	ctx, cancel := context.WithTimeout(ctx, 1500*time.Millisecond)
	defer cancel()
	for _, err := range s.publish(ctx, notifications(v, kind, sig, from)) {
		if err != nil {
			log.Printf("call notification failed kind=%s id=%s", kind, v.Call.CallId)
		}
	}
}

// Deadlines cover just pending invitations, active calls and uncommitted
// summaries. A worker crash leaves the sorted set available to other replicas.
func (s *Server) Run(ctx context.Context) {
	if s.voice != nil {
		go s.runVoice(ctx)
	}
	if s.relay != nil {
		go s.sampleMetrics(ctx)
	}
	timer := time.NewTicker(500 * time.Millisecond)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		ids, err := s.kv.Do(ctx, s.kv.B().Arbitrary("ZRANGEBYSCORE").Keys(dueKey).Args("-inf", num(s.now().UnixMilli()), "LIMIT", "0", "128").Build()).AsStrSlice()
		if err != nil {
			log.Print("call deadlines unavailable")
			continue
		}
		var wg sync.WaitGroup
		sem := make(chan struct{}, 16)
		for _, id := range ids {
			sem <- struct{}{}
			wg.Go(func() {
				defer func() { <-sem }()
				job, cancel := context.WithTimeout(ctx, 4*time.Second)
				defer cancel()
				if err := s.due(job, id); err != nil {
					log.Printf("call deadline failed id=%s", id)
				}
			})
		}
		wg.Wait()
	}
}

func (s *Server) due(ctx context.Context, id string) error {
	v, changed, err := s.mutate(ctx, id, nil, func(v *pb.Stored, now int64) (bool, error) {
		if v.Call.Phase != pb.Phase_RINGING || v.RetryAt == 0 || v.RetryAt > now {
			return false, nil
		}
		v.Attempts++
		v.RetryAt = now + 4000
		if v.Attempts >= 2 {
			v.RetryAt = 0
		}
		return true, nil
	})
	if err != nil {
		var e *rpc.RemoteError
		if !errors.As(err, &e) || e.Code != int32(pb.ErrorCode_CALL_NOT_FOUND) {
			return err
		}
	} else if v.Call.Phase != pb.Phase_ENDED {
		if changed {
			s.notify(ctx, v, "call.invite", nil, 0)
		}
		return nil
	} else {
		c := v.Call
		record := &message.CallContent{CallId: id, Video: c.Video, Result: c.Reason.String()}
		if c.ConnectedAtMs > 0 {
			record.DurationMs = max(0, c.EndedAtMs-c.ConnectedAtMs)
		}
		if _, err = s.record(ctx, &message.RecordCallRequest{CallerId: c.CallerId, CalleeId: c.CalleeId, Call: record}); err != nil {
			_ = s.kv.Do(ctx, s.kv.B().Arbitrary("ZADD").Keys(dueKey).Args("XX", num(s.now().UnixMilli()+3000), id).Build()).Error()
			return err
		}
	}
	return s.kv.Do(ctx, s.kv.B().Zrem().Key(dueKey).Member(id).Build()).Error()
}
