//go:build integration

package message

import (
	"context"
	"fmt"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	pushpb "github.com/nyan233/airim/service/syspush/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/proto"
)

func (*privateChecks) BatchPushTargets(_ *lrpcctx.Context, req *userpb.PushTargetsRequest) (*userpb.PushTargetsResponse, error) {
	out := &userpb.PushTargetsResponse{Status: &userpb.Status{}}
	for _, c := range req.Candidates {
		target := &userpb.PushTarget{Active: true}
		if c.DeviceId == "phone" {
			target.BindingRef = fmt.Sprintf("%032x", c.UserId)
		}
		out.Targets = append(out.Targets, target)
	}
	return out, nil
}

func TestOfflineHandoffAndUnreadGaps(t *testing.T) {
	dbtest.Isolate(t)
	t.Setenv("AIRIM_SYSPUSH_ENABLED", "1")
	checks := new(privateChecks)
	checks.serve(t, "user", "AIRIM_USER_ADDR")
	ctx := t.Context()
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	bus := new(recordingBus)
	s.direct.bus = bus
	now := time.Now().UnixMilli()
	// Own, read-through, skipped, individually read, revoked, new.
	for _, cid := range []int64{10, 11, -1} {
		for i, uid := range []int64{1, 2, 1, 1, 1, 1} {
			id := int64(i + 1)
			row := &model.Meta{Key: key(cid, id), MsgId: id, SenderId: uid, ConversationId: cid, ClientMsgId: fmt.Sprint(id), SentAtMs: now, Kind: 1}
			if id == 5 {
				row.RevokedAtMs = now
			}
			if _, err := s.db.Insert(ctx, row); err != nil {
				t.Fatal(err)
			}
		}
		state, err := proto.Marshal(&pb.ReadState{ReadThrough: 1, Extra: []*pb.ReadRange{{First: 4, Last: 4}}})
		if err != nil {
			t.Fatal(err)
		}
		if _, err = s.db.Insert(ctx, &model.Read{Key: key(cid, 2), State: state}); err != nil {
			t.Fatal(err)
		}
	}
	h := newTestHint(1, 2, 10, 6)
	h.entry.SentAtMs = now
	h.senderName = "小林"
	other := newTestHint(1, 2, 11, 6)
	other.entry.SentAtMs = now
	publish := func(_ context.Context, jobs []user.Hint) []error {
		for _, j := range jobs {
			if j.UserID == 1 && j.Report != nil {
				t.Fatal("sender opted in")
			}
			if j.UserID == 2 {
				j.Report("desktop", true)
				j.Report("tablet", false)
				j.Report("phone", false)
			}
		}
		return make([]error, len(jobs))
	}
	rejected, _ := push.NewEvent(push.Chat, other.eventID, now, &pushpb.Push{BindingRef: fmt.Sprintf("%032x", 2), ConversationRef: push.ConversationRef(2, "phone", 1, ""), Title: "N", Body: "B"})
	bus.reject = rejected.EventId
	out, err := s.handlePrivatePush(ctx, testPushBatch(t, h, other), publish)
	if err != nil || out.Results[0].Retryable || !out.Results[1].Retryable || len(bus.messages) != 1 {
		t.Fatalf("partial receipts %v %v messages=%d", out, err, len(bus.messages))
	}
	payload := new(pushpb.Push)
	msg := bus.messages[0]
	if proto.Unmarshal(msg.Payload, payload) != nil || msg.Topic != push.Topic || payload.Title != "小林（2 条未读）" || payload.Body != "hello" || payload.ConversationRef != push.ConversationRef(2, "phone", 1, "") {
		t.Fatal("private preview", payload)
	}
	if _, err = s.db.Insert(ctx, &model.GroupStream{GroupId: "room", LatestMsgId: 6}, "group_id", "latest_msg_id"); err != nil {
		t.Fatal(err)
	}
	m := &remoteMessage{input: 0, source: "group-6", group: "room", entry: h.entry, senderName: "小林", groupName: "项目组"}
	var batch offlineBatch
	for _, uid := range []int64{1, 2, 3} {
		batch.add(m, uid, "phone")
	}
	s.fallback(ctx, &batch)
	if len(bus.messages) != 3 || len(batch.failed) > 0 {
		t.Fatal("group handoff", batch.failed)
	}
	for i, expected := range []string{"项目组（2 条未读）", "项目组（5 条未读）"} {
		if proto.Unmarshal(bus.messages[i+1].Payload, payload) != nil || payload.Title != expected || payload.Body != "小林：hello" {
			t.Fatal("group preview", payload)
		}
	}
	counts, err := s.unreadForPush(ctx, m, []offlineDevice{{candidate: &userpb.PushCandidate{UserId: 3}, joinedAfter: 5}})
	if err != nil || counts[3] != 1 {
		t.Fatalf("joined before latest message: %v %v", counts, err)
	}
	var late offlineBatch
	late.addAfter(m, 3, "phone", 6)
	if len(late.devices) != 0 {
		t.Fatal("replayed pre-join alert")
	}
	for _, id := range []int64{1, 2, 4, 5} {
		h.msgID = id
		h.entry.MsgId = id
		if _, err = s.handlePrivatePush(ctx, testPushBatch(t, h), publish); err != nil || len(bus.messages) != 3 {
			t.Fatal("read or revoked input notified", id)
		}
	}
}
