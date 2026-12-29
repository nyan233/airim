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
	"github.com/spaolacci/murmur3"
	"google.golang.org/protobuf/proto"
)

type recordingBus struct {
	pushBus
	messages                 []*mqpb.Message
	reject                   string
	topicRequest, subRequest *mqpb.AdminRequest
	topic                    *mqpb.Topic
	sub                      *mqpb.Subscription
}

func (b *recordingBus) PublishBatch(_ context.Context, req *mqpb.PublishBatchRequest) (*mqpb.PublishBatchResponse, error) {
	res := new(mqpb.PublishBatchResponse)
	for _, m := range req.Messages {
		if m.EventId == b.reject {
			res.Results = append(res.Results, &mqpb.PublishResponse{Status: &mqpb.Status{Source: "mq", Code: int32(mqpb.ErrorCode_MQ_BUSY)}})
			continue
		}
		b.messages = append(b.messages, m)
		res.Results = append(res.Results, &mqpb.PublishResponse{Location: &mqpb.Location{Topic: m.Topic}})
	}
	return res, nil
}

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
	return directHint{kind: "message.new", eventID: fmt.Sprintf("u%d-c%d-m%d", user, conversation, msg), userID: user, peerID: peer, convID: conversation, msgID: msg, entry: testPushEntry(user, msg)}
}

func testPushEntry(sender, id int64) *pb.Entry {
	return &pb.Entry{MsgId: id, SenderId: sender, SentAtMs: 1, ClientMsgId: "client", Kind: pb.Kind_KIND_TEXT,
		Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: "hello"}}}}
}

// Previous subscriptions and pending retries contained one hint per recipient.
func testLegacyBatch(t *testing.T, hints ...directHint) *mqpb.DeliveryBatchRequest {
	t.Helper()
	req := testPushBatch(t, hints...)
	for _, item := range req.Items {
		m := item.Message
		var h pb.NotificationHint
		if err := proto.Unmarshal(m.Payload, &h); err != nil {
			t.Fatal(err)
		}
		for _, u := range h.Updates {
			u.Entries = nil
		}
		m.Topic, m.SchemaVersion, m.Hash = recipientPushTopic, 1, murmur3.Sum64([]byte(m.PartitionKey))
		m.Payload, _ = proto.Marshal(&h)
	}
	return req
}

func TestPrivateNewExcludesOnlySendingDevice(t *testing.T) {
	for _, tc := range []struct {
		owner, peer  int64
		device, kind string
	}{
		{3, 7, "phone", "message.new"},
		{7, 3, "desktop", "message.new"},
		{7, 3, "", "message.new"},
		{7, 3, "phone", "message.revoked"},
	} {
		target := conversationTarget{owner: tc.owner, peer: tc.peer, device: tc.device}
		var hints directHints
		h := target.notifyMessage(&hints, &stream{id: 9}, 5, tc.kind)
		if tc.kind == "message.new" {
			h.entry = testPushEntry(tc.owner, 5)
		}
		if len(hints) != 1 {
			t.Fatal("private event duplicated in MQ")
		}
		groups, err := groupPush(testPushBatch(t, hints...))
		if err != nil || len(groups) != 2 {
			t.Fatal(err, groups)
		}
		for _, g := range groups {
			job, err := g.job()
			if err != nil || job.Notification == nil {
				t.Fatal(err, job)
			}
			var h pb.NotificationHint
			if err := proto.Unmarshal(job.Notification.Payload, &h); err != nil || h.ExcludeDeviceId != "" || h.MsgId != 5 {
				t.Fatal("unexpected device payload", err, &h)
			}
			if tc.kind == "message.new" && job.UserID == tc.owner && tc.device != "" {
				if n, ok := job.ByDevice[tc.device]; !ok || n != nil || len(job.ByDevice) != 1 {
					t.Fatalf("wrong sender exclusion for %+v: %+v", tc, job)
				}
			} else if len(job.ByDevice) != 0 {
				t.Fatalf("unexpected exclusion for %+v: %+v", tc, job)
			}
		}
	}
}

func TestMixedPrivatePushKeepsLatestEligibleUpdatePerDevice(t *testing.T) {
	phone, desktop := newTestHint(7, 3, 13, 203), newTestHint(7, 3, 13, 202)
	phone.excludeDeviceID, desktop.excludeDeviceID = "phone", "desktop"
	other := newTestHint(7, 4, 14, 9)
	other.excludeDeviceID = "phone"
	req := testLegacyBatch(t, phone, newTestHint(7, 3, 13, 201), other, desktop)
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
	req := testLegacyBatch(t, newTestHint(7, 3, 13, 201), newTestHint(7, 3, 13, 203), newTestHint(7, 3, 13, 200),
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
	res, err := s.handlePrivatePush(t.Context(), testLegacyBatch(t, hints...), func(_ context.Context, jobs []user.Hint) []error {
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
func TestPartialPublishKeepsOnlyUnconfirmedHints(t *testing.T) {
	var q directDelivery
	b := &recordingBus{reject: "u1-c9-m1"}
	q.bus = b
	req := testPushBatch(t, newTestHint(1, 2, 9, 1), newTestHint(2, 1, 9, 1))
	batch := &mqpb.PublishBatchRequest{Messages: []*mqpb.Message{req.Items[0].Message, req.Items[1].Message}}
	failed, err := q.publish(t.Context(), batch)
	if err == nil || len(failed) != 1 || failed[0].EventId != b.reject || failed[0].PartitionKey != "1" || len(b.messages) != 1 || b.messages[0].PartitionKey != "2" {
		t.Fatal(failed, err)
	}
}

func (b *recordingBus) CreateTopic(_ context.Context, r *mqpb.AdminRequest) (*mqpb.AdminResponse, error) {
	b.topicRequest = r
	b.topic = r.TopicConfig
	return &mqpb.AdminResponse{}, nil
}

func (b *recordingBus) CreateSubscription(_ context.Context, r *mqpb.AdminRequest) (*mqpb.AdminResponse, error) {
	b.subRequest = r
	b.sub = r.SubscriptionConfig
	return &mqpb.AdminResponse{}, nil
}

func TestPrivatePushRoutingAndLegacyRetry(t *testing.T) {
	b := new(recordingBus)
	q := &directDelivery{bus: b}
	if err := q.subscribe(t.Context()); err != nil {
		t.Fatal(err)
	}
	if b.topicRequest.OperationId != "message.private.push.topic.v3" || b.subRequest.OperationId != "message.private.push.subscription.v3" {
		t.Fatal("ordered subscription must not overwrite v2 registration")
	}
	if b.topic.Partitions != 1 || b.topic.Mode != mqpb.DeliveryMode_ORDERED || b.topic.SyncMode != mqpb.SyncMode_ASYNC || b.topic.MaxInflightPerPartition != 1 || !b.sub.RetryUnknown || b.sub.BatchSize != 500 || b.sub.Topic != b.topic.Name {
		t.Fatal(b.topic, b.sub)
	}
	r := testPushBatch(t, newTestHint(7, 3, 13, 5), newTestHint(7, 4, 14, 6), newTestHint(3, 7, 13, 5))
	m := r.Items[0].Message
	if m.Topic != b.topic.Name || m.PartitionKey != "7" || m.Hash != murmur3.Sum64([]byte("3:7")) || m.Hash == r.Items[1].Message.Hash || m.Hash != r.Items[2].Message.Hash {
		t.Fatal("both directions must share the conversation hash")
	}
	r = testLegacyBatch(t, newTestHint(7, 3, 13, 5))
	m = r.Items[0].Message
	m.Topic, m.Hash = legacyPushTopic, 0
	if failed, err := q.publish(t.Context(), &mqpb.PublishBatchRequest{Messages: []*mqpb.Message{m}}); err != nil || len(failed) != 0 {
		t.Fatal("could not retire legacy retry", failed, err)
	}
	if _, err := groupPush(&mqpb.DeliveryBatchRequest{Items: r.Items[:1]}); err != nil {
		t.Fatal("legacy backlog rejected", err)
	}
}
