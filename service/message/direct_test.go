package message

import (
	"context"
	"errors"
	"fmt"
	"testing"

	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"google.golang.org/protobuf/proto"
	"time"
)

func testPushBatch(t *testing.T, hints ...directHint) *mqpb.DeliveryBatchRequest {
	t.Helper()
	req := new(mqpb.DeliveryBatchRequest)
	for i, h := range hints {
		m, err := h.event()
		if err != nil {
			t.Fatal(err)
		}
		req.Items = append(req.Items, &mqpb.DeliveryRequest{Message: m, Offset: uint64(i), SubscriptionId: pushSubscription})
	}
	return req
}

func newTestHint(user, peer, conversation, msg int64) directHint {
	return directHint{kind: "message.new", eventID: fmt.Sprintf("u%d-c%d-m%d", user, conversation, msg), userID: user, peerID: peer, convID: conversation, msgID: msg}
}

func TestMixedPrivatePushKeepsLatestEligibleUpdatePerDevice(t *testing.T) {
	phone, desktop := newTestHint(7, 3, 13, 203), newTestHint(7, 3, 13, 202)
	phone.excludeDeviceID, desktop.excludeDeviceID = "phone", "desktop"
	other := newTestHint(7, 4, 14, 9)
	other.excludeDeviceID = "phone"
	req := testPushBatch(t, phone, newTestHint(7, 3, 13, 201), other, desktop)
	var s Server
	reply, err := s.handlePrivatePush(t.Context(), req, func(_ context.Context, jobs []user.Hint) []error {
		if len(jobs) != 1 || len(jobs[0].ByDevice) != 2 {
			t.Fatal("expected one merged job", jobs)
		}
		check := func(n *mqtt.Notification, first int64, size int) {
			t.Helper()
			var h pb.NotificationHint
			if err := proto.Unmarshal(n.GetPayload(), &h); err != nil || h.ExcludeDeviceId != "" ||
				h.MsgId != first || h.PeerId != 3 || len(h.Updates) != size || h.Updates[0].LastMsgId != first ||
				(size == 2 && (h.Updates[1].ConversationId != 14 || h.Updates[1].LastMsgId != 9)) {
				t.Fatal("wrong device update", err, &h)
			}
		}
		job := jobs[0]
		check(job.Notification, 203, 2)
		check(job.ByDevice["phone"], 202, 1)
		check(job.ByDevice["desktop"], 203, 2)
		if job.ByDevice["phone"].EventId != desktop.eventID {
			t.Fatal("device inherited an excluded event ID")
		}
		return []error{nil}
	})
	if err != nil || len(reply.GetResults()) != len(req.Items) {
		t.Fatal(err, reply)
	}
}

func TestMergeOnlyNewMessagesAndRetryFailedRecipient(t *testing.T) {
	req := testPushBatch(t, newTestHint(7, 3, 13, 201), newTestHint(7, 3, 13, 203), newTestHint(7, 3, 13, 200),
		newTestHint(7, 4, 14, 9), newTestHint(3, 7, 13, 200),
		directHint{eventID: "revoke", kind: "message.revoked", userID: 7, peerID: 3, msgID: 200},
		directHint{eventID: "block-13:203:0", kind: blockWritten, userID: 7, peerID: 3, msgID: 203},
		directHint{eventID: "read", kind: "message.read", userID: 7, peerID: 3})
	var s Server
	send := func(_ context.Context, jobs []user.Hint) []error {
		if len(jobs) != 5 {
			t.Fatalf("got %d notifications", len(jobs))
		}
		var h pb.NotificationHint
		if err := proto.Unmarshal(jobs[0].Notification.Payload, &h); err != nil {
			t.Fatal(err)
		}
		if jobs[0].UserID != 7 || h.PeerId != 3 || h.MsgId != 203 || len(h.Updates) != 2 || h.Updates[0].ConversationId != 13 || h.Updates[0].LastMsgId != 203 || h.Updates[1].ConversationId != 14 || h.Updates[1].LastMsgId != 9 {
			t.Fatalf("bad update %v", &h)
		}
		if jobs[1].UserID != 3 || jobs[1].Notification.EventId != "u3-c13-m200" || jobs[2].Notification.EventType != "message.revoked" || jobs[3].Notification.EventId != "block-13-203-0" || jobs[4].Notification.EventType != "message.read" {
			t.Fatal("lost other event")
		}
		return []error{errors.New("route busy"), nil, nil, nil, nil}
	}
	res, err := s.handlePrivatePush(t.Context(), req, send)
	if err != nil || len(res.Results) != 8 {
		t.Fatal(res, err)
	}
	for i, r := range res.Results {
		if r.Status == nil || r.Retryable != (i < 4) || (r.Status.Code != 0) != (i < 4) {
			t.Errorf("result %d %v", i, r)
		}
	}
}
func TestPush500UsersRespectLookupLimit(t *testing.T) {
	var hints directHints
	for i := int64(1); i <= 500; i++ {
		hints = append(hints, newTestHint(i, 501, i, 1))
	}
	calls := 0
	var s Server
	res, err := s.handlePrivatePush(t.Context(), testPushBatch(t, hints...), func(_ context.Context, jobs []user.Hint) []error {
		calls++
		if len(jobs) != 100 {
			t.Fatal(len(jobs))
		}
		return make([]error, len(jobs))
	})
	if err != nil || calls != 5 || len(res.Results) != 500 {
		t.Fatal(err, calls)
	}
}
func TestDirectWorkersBoundedAndNonBlocking(t *testing.T) {
	var q directDelivery
	entered := make(chan struct{}, directWorkers)
	release := make(chan struct{})
	q.start(t.Context(), func(ctx context.Context, hint directHint) error {
		if hint.kind == "slow" {
			entered <- struct{}{}
			select {
			case <-release:
			case <-ctx.Done():
				return ctx.Err()
			}
		}
		return errors.New("broker unavailable")
	})
	for range directWorkers {
		q.submit(directHint{kind: "slow"})
	}
	timeout := time.After(3 * time.Second)
	for range directWorkers {
		select {
		case <-entered:
		case <-timeout:
			t.Fatal("workers did not start")
		}
	}
	done := make(chan struct{})
	go func() {
		for range directCapacity + 1 {
			q.submit(directHint{})
		}
		close(done)
	}()
	select {
	case <-done:
	case <-timeout:
		t.Fatal("full queue held up the sender")
	}
	if q.dropped.Load() != 1 || q.pending.Load() != directWorkers+directCapacity {
		t.Fatalf("dropped %d, pending %d", q.dropped.Load(), q.pending.Load())
	}
	close(release)
	for q.pending.Load() != 0 {
		select {
		case <-timeout:
			t.Fatal("failed RPCs did not release workers")
		case <-time.After(time.Millisecond):
		}
	}
	if q.failed.Load() != directWorkers+directCapacity {
		t.Fatalf("failed RPC count %d", q.failed.Load())
	}
}

func TestDirectWorkerUsesServiceLifetime(t *testing.T) {
	ctx, stop := context.WithCancel(t.Context())
	defer stop()
	var q directDelivery
	active := make(chan context.Context, 1)
	q.start(ctx, func(attempt context.Context, _ directHint) error {
		active <- attempt
		<-attempt.Done()
		return attempt.Err()
	})
	q.submit(directHint{})
	select {
	case attempt := <-active:
		if _, ok := attempt.Deadline(); !ok {
			t.Fatal("no RPC deadline")
		}
		stop()
		select {
		case <-attempt.Done():
		case <-time.After(time.Second):
			t.Fatal("push outlived service cancellation")
		}
	case <-time.After(time.Second):
		t.Fatal("push did not start")
	}
}
