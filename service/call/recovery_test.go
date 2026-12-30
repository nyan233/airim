package call

import (
	"context"
	"fmt"
	"strings"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	meta "github.com/nyan233/airim/infra/service/metakv/client/pb"
	client "github.com/nyan233/airim/service/call/client"
	"github.com/nyan233/airim/service/call/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

func TestRecoveryFromCallee(t *testing.T) {
	s, tick := fixture(t)
	id, err := s.Invite(caller, &pb.InviteRequest{PeerId: 2, Video: true, RequestId: "test-recovery-01", RecoverySupported: true})
	if err != nil {
		t.Fatal(err)
	}
	action := &pb.ActionRequest{CallId: id.Update.Call.CallId, RecoverySupported: true}
	if _, err = s.Accept(phone, action); err != nil {
		t.Fatal(err)
	}
	send := func(who context.Context, g uint32, rebuild bool) error {
		kind := pb.SignalKind_OFFER
		if who == phone {
			kind = pb.SignalKind_ANSWER
		}
		_, err := s.Signal(who, &pb.SignalRequest{CallId: action.CallId, Signal: &pb.Signal{Generation: g, Seq: 1, Kind: kind, Sdp: "test", Rebuild: rebuild}})
		return err
	}
	sync := func(who context.Context, q *pb.SyncRequest) *pb.Update {
		q.CallId = action.CallId
		r, err := s.Sync(who, q)
		if err != nil {
			t.Fatal(err)
		}
		return r.Update
	}
	connect := func(g uint32) *pb.Call {
		if err := send(phone, g, false); err != nil {
			t.Fatal(err)
		}
		q := &pb.SyncRequest{Connected: true, Generation: g, Tracks: &pb.TrackState{Relayed: proto.Bool(true)}}
		sync(caller, q)
		return sync(phone, q).Call
	}
	if err = send(caller, 1, false); err != nil {
		t.Fatal(err)
	}
	start := connect(1).ConnectedAtMs
	sync(phone, &pb.SyncRequest{Generation: 1, Tracks: &pb.TrackState{VideoStalled: true}})
	if !sync(caller, &pb.SyncRequest{Generation: 1}).GetPeerTracks().GetVideoStalled() {
		t.Fatal("peer video health unavailable")
	}
	report := s.readSnapshot(t.Context())
	if report == nil || report.active != 1 || report.relayed != 1 {
		t.Fatal("call statistics should count the call once")
	}
	key := "recovery-request-01"
	q := &pb.SyncRequest{Generation: 1, RequestRecovery: key, CallId: action.CallId}
	_, err = s.Sync(pc, q)
	assertCode(t, err, pb.ErrorCode_CALL_FORBIDDEN)
	first := sync(phone, q)
	if first.Call.RecoveryReady || first.Call.RecoveryId != key || sync(phone, q).Call.Version != first.Call.Version {
		t.Fatal("duplicate request")
	}
	if sync(caller, &pb.SyncRequest{Generation: 1}).Call.RecoveryId != key {
		t.Fatal("lost recovery notification")
	}
	tick(3100)
	if repeated := sync(phone, q); repeated.Call.RecoveryId != key || repeated.Call.Version <= first.Call.Version || repeated.Call.RecoveryReady {
		t.Fatal("pending request did not retry a missed notification")
	}
	assertCode(t, send(caller, 2, false), pb.ErrorCode_CALL_CONFLICT)
	if !sync(caller, &pb.SyncRequest{Generation: 1, RequestRecovery: "recovery-request-02"}).Call.RecoveryReady {
		t.Fatal("simultaneous detection")
	}
	if err = send(caller, 2, false); err != nil {
		t.Fatal(err)
	}
	firstDeadline := sync(phone, q).Call.ExpiresAtMs
	assertCode(t, send(caller, 3, true), pb.ErrorCode_CALL_CONFLICT)
	tick(8100)
	if err = send(caller, 3, true); err != nil {
		t.Fatal(err)
	}
	if err = send(caller, 3, true); err != nil {
		t.Fatal(err)
	}
	update := sync(phone, q)
	if update.Call.ExpiresAtMs != firstDeadline || len(update.Signals) != 1 || !update.Signals[0].Rebuild || update.Call.RecoveryId != "" {
		t.Fatal("rebuild lost deadline or replay")
	}
	assertCode(t, send(caller, 4, true), pb.ErrorCode_CALL_CONFLICT)
	if c := connect(3); c.Phase != pb.Phase_CONNECTED || c.ConnectedAtMs != start {
		t.Fatal("recovery reset original time")
	}
	tick(6000)
	sync(caller, &pb.SyncRequest{Generation: 3, RequestRecovery: "recovery-request-03"})
	sync(phone, &pb.SyncRequest{Generation: 3, ReadyFor: "recovery-request-03"})
	if err = send(caller, 4, false); err != nil {
		t.Fatal(err)
	}
	if _, err = s.Hangup(phone, action); err != nil {
		t.Fatal(err)
	}
	if c := sync(caller, q).Call; c.Phase != pb.Phase_ENDED || c.RecoveryReady {
		t.Fatal("late signal resumed call")
	}
	report = s.readSnapshot(t.Context())
	if report == nil || report.active != 0 {
		t.Fatal("ended call still counted")
	}
}

type testRelayStore struct{ current meta.GetResponse }

func (s *testRelayStore) Get(context.Context, *meta.GetRequest) (*meta.GetResponse, error) {
	return &s.current, nil
}
func (s *testRelayStore) Put(_ context.Context, q *meta.PutRequest) (*meta.WriteResponse, error) {
	if q.Key != relayKey || q.GetVersion() != s.current.Version+1 {
		return &meta.WriteResponse{Conflict: true}, nil
	}
	s.current.Value = q.Value
	s.current.Version = q.GetVersion()
	s.current.Exists = true
	return &meta.WriteResponse{Version: q.GetVersion()}, nil
}
func TestRelayManagement(t *testing.T) {
	s, _ := fixture(t)
	s.relay = &relayControl{store: &testRelayStore{}, agentKey: []byte(strings.Repeat("x", 32))}
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "admin", Key: "1"})
	req := &pb.RelayRequest{Policy: defaults(), ExpectedVersion: proto.Uint64(0)}
	_, err := s.ManageRelay(caller, req)
	assertCode(t, err, pb.ErrorCode_CALL_FORBIDDEN)
	req.Policy.Enabled = false
	req.Policy.SessionKbps = 3000
	req.Policy.CapacityKbps = 100
	_, err = s.ManageRelay(ctx, req)
	assertCode(t, err, pb.ErrorCode_CALL_INVALID_ARGUMENT)
	req.Policy.CapacityKbps = 20000
	if _, err = s.ManageRelay(ctx, req); err != nil {
		t.Fatal(err)
	}
	var doc *pb.RelayPolicy
	if e := jjs.Unmarshal(s.relay.store.(*testRelayStore).current.Value, &doc); e != nil || !proto.Equal(doc, req.Policy) {
		t.Fatal("watcher could not decode the saved policy")
	}
	_, err = s.ManageRelay(ctx, req)
	assertCode(t, err, pb.ErrorCode_CALL_CONFLICT)
	n := &pb.RelayNode{Name: "test", State: "applied", AppliedVersion: 1}
	r := &pb.RelayReport{Node: n, Timestamp: s.now().Unix()}
	_, err = s.PollRelay(ctx, r)
	assertCode(t, err, pb.ErrorCode_CALL_FORBIDDEN)
	r.Signature = client.SignRelayReport(s.relay.agentKey, n, r.Timestamp)
	if _, err = s.PollRelay(ctx, r); err != nil {
		t.Fatal(err)
	}
	// Even a failed telemetry write must still return the local policy.
	if err = s.kv.Do(ctx, s.kv.B().Set().Key(nodesKey).Value("wrong-type").Build()).Error(); err != nil {
		t.Fatal(err)
	}
	response, err := s.PollRelay(ctx, r)
	if err != nil || response.GetState().GetPolicy() == nil || s.stats.reportErrors.Load() != 1 {
		t.Fatalf("node could not poll policy during telemetry failure: %v", err)
	}
	// A read of the saved policy must not query the telemetry store.
	s.kv = nil
	out, err := s.ManageRelay(ctx, &pb.RelayRequest{})
	if err != nil || !proto.Equal(out.State.Policy, req.Policy) || out.State.Version != 1 {
		t.Fatalf("policy missing: %v", err)
	}
	fields := out.State.ProtoReflect().Descriptor().Fields()
	if fields.Len() != 3 || fields.ByName("policy") == nil || fields.ByName("version") == nil || fields.ByName("configured") == nil {
		t.Fatal("relay configuration response includes non-configuration fields")
	}
}

func TestRelayGrantScope(t *testing.T) {
	s, _ := fixture(t)
	s.turn = []string{"turn:test:3478?transport=udp"}
	s.secret = strings.Repeat("x", 32)
	a := invite(t, s)
	first, err := s.Accept(phone, a)
	if err != nil || len(first.IceServers) != 1 {
		t.Fatal("grant missing")
	}
	again, _ := s.Sync(phone, &pb.SyncRequest{CallId: a.CallId})
	peer, _ := s.Sync(caller, &pb.SyncRequest{CallId: a.CallId})
	other, _ := s.Sync(pc, &pb.SyncRequest{CallId: a.CallId})
	if !proto.Equal(first.IceServers[0], again.IceServers[0]) || peer.IceServers[0].Username == again.IceServers[0].Username || strings.Contains(first.IceServers[0].Username, a.CallId) || len(other.IceServers) != 0 {
		t.Fatal("grant scope or idempotence")
	}
	if _, err = s.Hangup(phone, a); err != nil {
		t.Fatal(err)
	}
	if len(s.ice(phone, actor{uid: 2, device: "phone"}, first.Update.Call)) != 0 {
		t.Fatal("issued grant after hangup")
	}
}

func TestRelayGrantsRateLimitOnlyNewIssues(t *testing.T) {
	s, _ := fixture(t)
	s.turn = []string{"turn:test:3478?transport=udp"}
	s.stun = []string{"stun:test"}
	s.secret = strings.Repeat("x", 32)
	limit := int(defaults().GrantsPerMinute)
	for i := 0; i <= limit; i++ {
		inv, err := s.Invite(caller, &pb.InviteRequest{RequestId: fmt.Sprintf("quota-probe-%06d", i), PeerId: 2})
		if err != nil {
			t.Fatal(err)
		}
		action := &pb.ActionRequest{CallId: inv.Update.Call.CallId}
		grant, err := s.Accept(phone, action)
		if err != nil {
			t.Fatal(err)
		}
		expected := 2
		if i == limit {
			expected = 1
		}
		if len(grant.IceServers) != expected || grant.IceServers[0].Credential != "" {
			t.Fatal("unexpected grant scope", i)
		}
		for range 3 {
			again, err := s.Sync(phone, &pb.SyncRequest{CallId: action.CallId})
			if err != nil || len(again.IceServers) != expected {
				t.Fatal("heartbeat exhausted the quota", i)
			}
		}
		if _, err = s.Hangup(phone, action); err != nil {
			t.Fatal(err)
		}
	}
}
