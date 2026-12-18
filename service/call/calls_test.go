package call

import (
	"context"
	"errors"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/alicebob/miniredis/v2"
	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/call/client/pb"
	mp "github.com/nyan233/airim/service/message/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"github.com/valkey-io/valkey-go"
	"google.golang.org/protobuf/proto"
)

func as(uid int64, device string) context.Context {
	return rpc.WithIdentity(context.Background(), rpc.Identity{Key: num(uid), Type: "user", DeviceID: device})
}

var caller = as(1, "pc")
var phone = as(2, "phone")
var pc = as(2, "laptop")

func fixture(t *testing.T) (*Server, func(int64)) {
	t.Helper()
	db := miniredis.RunT(t)
	kv, err := valkey.NewClient(valkey.ClientOption{InitAddress: []string{db.Addr()}, DisableCache: true})
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(kv.Close)
	clock := time.Unix(1700000000, 0)
	s := &Server{kv: kv, now: func() time.Time { return clock },
		allowed: func(context.Context, int64, int64) error { return nil },
		publish: func(context.Context, []user.Hint) []error { return nil },
		record:  func(context.Context, *mp.RecordCallRequest) (*mp.MessageResponse, error) { return nil, nil },
	}
	return s, func(ms int64) { clock = clock.Add(time.Duration(ms) * time.Millisecond) }
}
func invite(t *testing.T, s *Server) *pb.ActionRequest {
	t.Helper()
	r, err := s.Invite(caller, &pb.InviteRequest{PeerId: 2, Video: true, RequestId: "0123456789abcdef"})
	if err != nil {
		t.Fatal(err)
	}
	return &pb.ActionRequest{CallId: r.Update.Call.CallId}
}
func assertCode(t *testing.T, err error, code pb.ErrorCode) {
	t.Helper()
	var re *rpc.RemoteError
	if !errors.As(err, &re) || re.Source != "call" || int32(code) != re.Code {
		t.Fatalf("got %v, want %v", err, code)
	}
}

func TestAnswerOnOneDevice(t *testing.T) {
	s, _ := fixture(t)
	req := invite(t, s)
	if req.CallId != invite(t, s).CallId {
		t.Fatal("retry created a second call")
	}
	var wg sync.WaitGroup
	var win [2]bool
	for i, ctx := range []context.Context{phone, pc} {
		wg.Go(func() {
			_, err := s.Accept(ctx, req)
			if err == nil {
				win[i] = true
			} else {
				assertCode(t, err, pb.ErrorCode_CALL_CONFLICT)
			}
		})
	}
	wg.Wait()
	if win[0] == win[1] {
		t.Fatal(win)
	}
	winner, loser := phone, pc
	if win[1] {
		winner, loser = pc, phone
	}
	if _, err := s.Accept(winner, req); err != nil {
		t.Fatal(err)
	}
	if _, err := s.Hangup(loser, req); err == nil {
		t.Fatal("lost device can hang up")
	}
	r, err := s.Sync(loser, &pb.SyncRequest{CallId: req.CallId})
	if err != nil || !r.Update.AnsweredElsewhere || len(r.IceServers) > 0 {
		t.Fatal(r, err)
	}
	_, err = s.Sync(as(3, "attacker"), &pb.SyncRequest{CallId: req.CallId})
	assertCode(t, err, pb.ErrorCode_CALL_FORBIDDEN)
	_, err = s.Invite(pc, &pb.InviteRequest{PeerId: 1, RequestId: "0000000000000000"})
	assertCode(t, err, pb.ErrorCode_CALL_BUSY)
	b, err := s.Invite(as(3, "other"), &pb.InviteRequest{PeerId: 2, RequestId: "0000000000000000"})
	if err != nil || b.Update.Call.Reason != pb.Reason_BUSY {
		t.Fatal(b, err)
	}
	if _, err = s.Hangup(winner, req); err != nil {
		t.Fatal(err)
	}
	if id, _ := s.get(caller, busy(1)); id != "" {
		t.Fatal(id)
	}
}

func TestSignalReplayAndLiveness(t *testing.T) {
	s, tick := fixture(t)
	s.turn = []string{"turn:test"}
	s.secret = strings.Repeat("x", 32)
	req := invite(t, s)
	if _, err := s.Accept(phone, req); err != nil {
		t.Fatal(err)
	}
	var sent []*mqtt.Notification
	s.publish = func(_ context.Context, h []user.Hint) []error {
		if len(h) == 1 {
			if h[0].Notification != nil || len(h[0].ByDevice) != 1 {
				t.Fatal("broadcast signal")
			}
			for _, n := range h[0].ByDevice {
				sent = append(sent, n)
			}
		}
		return nil
	}
	send := func(ctx context.Context, sig *pb.Signal) error {
		_, err := s.Signal(ctx, &pb.SignalRequest{CallId: req.CallId, Signal: sig})
		return err
	}
	offer := &pb.Signal{Kind: pb.SignalKind_OFFER, Sdp: "offer", Generation: 1, Seq: 1}
	ice := &pb.Signal{Kind: pb.SignalKind_ICE, Generation: 1, Seq: 2, Complete: true}
	assertCode(t, send(caller, ice), pb.ErrorCode_CALL_SIGNAL_ORDER)
	assertCode(t, send(pc, offer), pb.ErrorCode_CALL_FORBIDDEN)
	for _, sig := range []*pb.Signal{offer, offer, ice} {
		if err := send(caller, sig); err != nil {
			t.Fatal(err)
		}
	}
	if len(sent) != 2 {
		t.Fatal(len(sent))
	}
	u := &pb.Update{}
	if err := proto.Unmarshal(sent[0].Payload, u); err != nil || !proto.Equal(offer, u.Signals[0]) {
		t.Fatal(err)
	}
	r, err := s.Sync(phone, &pb.SyncRequest{CallId: req.CallId, Generation: 1, AfterSeq: 1})
	if err != nil || len(r.Update.Signals) != 1 || !proto.Equal(ice, r.Update.Signals[0]) || r.IceServers[0].Credential == "" {
		t.Fatal(r, err)
	}
	if err = send(phone, &pb.Signal{Kind: pb.SignalKind_ANSWER, Generation: 1, Seq: 1, Sdp: "answer"}); err != nil {
		t.Fatal(err)
	}
	q := &pb.SyncRequest{CallId: req.CallId, Connected: true, Generation: 1}
	for _, who := range []context.Context{phone, caller} {
		tick(100)
		if r, err = s.Sync(who, q); err != nil {
			t.Fatal(err)
		}
	}
	if r.Update.Call.Phase != pb.Phase_CONNECTED {
		t.Fatal(r)
	}
	tick(30000)
	if _, err = s.Sync(caller, q); err != nil {
		t.Fatal(err)
	}
	tick(31000)
	if err = s.due(caller, req.CallId); err != nil {
		t.Fatal(err)
	}
	r, err = s.Sync(phone, q)
	if err != nil || r.Update.Call.Phase != pb.Phase_ENDED || len(r.Update.Signals) != 0 || len(r.IceServers) > 0 {
		t.Fatal(r, err)
	}
}

func TestMissedAndRetryHistory(t *testing.T) {
	s, tick := fixture(t)
	calls := 0
	s.publish = func(_ context.Context, h []user.Hint) []error { calls++; return nil }
	req := invite(t, s)
	tick(2100)
	if err := s.due(caller, req.CallId); err != nil || calls != 2 {
		t.Fatal(err, calls)
	}
	if _, err := s.Sync(phone, &pb.SyncRequest{CallId: req.CallId, Ringing: true}); err != nil {
		t.Fatal(err)
	}
	tick(4500)
	if err := s.due(caller, req.CallId); err != nil || calls != 2 {
		t.Fatal(err, calls)
	}
	tick(25_000)
	var records []*mp.RecordCallRequest
	s.record = func(_ context.Context, r *mp.RecordCallRequest) (*mp.MessageResponse, error) {
		records = append(records, r)
		if len(records) == 1 {
			return nil, errors.New("unavailable")
		}
		return nil, nil
	}
	if err := s.due(caller, req.CallId); err == nil {
		t.Fatal("expected retry")
	}
	tick(3100)
	if err := s.due(caller, req.CallId); err != nil {
		t.Fatal(err)
	}
	if len(records) != 2 || !proto.Equal(records[0], records[1]) || records[1].Call.Result != "MISSED" {
		t.Fatal(records)
	}
	if n, err := s.kv.Do(caller, s.kv.B().Zcard().Key(dueKey).Build()).AsInt64(); err != nil || n != 0 {
		t.Fatal(n, err)
	}
}
func TestRestartAndCancelRouting(t *testing.T) {
	s, _ := fixture(t)
	req := invite(t, s)
	if _, err := s.Accept(phone, req); err != nil {
		t.Fatal(err)
	}
	send := func(who context.Context, kind pb.SignalKind, gen uint32) error {
		_, err := s.Signal(who, &pb.SignalRequest{CallId: req.CallId, Signal: &pb.Signal{Generation: gen, Kind: kind, Sdp: "v=0", Seq: 1}})
		return err
	}
	if err := send(caller, pb.SignalKind_OFFER, 1); err != nil {
		t.Fatal(err)
	}
	if err := send(phone, pb.SignalKind_ANSWER, 1); err != nil {
		t.Fatal(err)
	}
	for _, who := range []context.Context{caller, phone} {
		if _, err := s.Sync(who, &pb.SyncRequest{CallId: req.CallId, Connected: true, Generation: 1}); err != nil {
			t.Fatal(err)
		}
	}
	if err := send(caller, pb.SignalKind_OFFER, 2); err != nil {
		t.Fatal(err)
	}
	assertCode(t, send(phone, pb.SignalKind_ANSWER, 1), pb.ErrorCode_CALL_CONFLICT)
	r, err := s.Sync(phone, &pb.SyncRequest{CallId: req.CallId, Generation: 1, AfterSeq: 1})
	if err != nil || len(r.Update.Signals) != 1 || r.Update.Signals[0].Generation != 2 {
		t.Fatal(r, err)
	}
	if err = send(phone, pb.SignalKind_ANSWER, 2); err != nil {
		t.Fatal(err)
	}
	v := &pb.Stored{Call: r.Update.Call, Origin: "pc", Winner: "phone"}
	h := notifications(v, "call.accepted", nil, 0)
	if len(h) != 2 || h[0].Notification != nil || h[0].ByDevice["pc"] == nil {
		t.Fatal("caller announcement was not device-bound")
	}
	for _, test := range []struct {
		n         *mqtt.Notification
		elsewhere bool
	}{{h[1].Notification, true}, {h[1].ByDevice["phone"], false}} {
		u := &pb.Update{}
		if test.n == nil || proto.Unmarshal(test.n.Payload, u) != nil || u.AnsweredElsewhere != test.elsewhere || len(u.Signals) > 0 {
			t.Fatal("incorrect multi-device update")
		}
	}
}
func TestNoBypass(t *testing.T) {
	s, _ := fixture(t)
	_, err := s.Invite(context.Background(), &pb.InviteRequest{PeerId: 2})
	assertCode(t, err, pb.ErrorCode_CALL_FORBIDDEN)
	s.allowed = func(context.Context, int64, int64) error { return forbidden() }
	_, err = s.Invite(caller, &pb.InviteRequest{PeerId: 2, RequestId: "0123456789abcdef"})
	assertCode(t, err, pb.ErrorCode_CALL_FORBIDDEN)
	if id, _ := s.get(caller, busy(1)); id != "" {
		t.Fatal(id)
	}
}
