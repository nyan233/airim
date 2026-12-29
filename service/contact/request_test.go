package contact

import (
	"testing"

	"github.com/nyan233/airim/service/contact/client/model"
	"github.com/nyan233/airim/service/contact/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestOnlyNewIncomingRequestCanFallback(t *testing.T) {
	row := &model.Pair{LowId: 2, HighId: 7, RequestedBy: 7, State: pending, ApplicationVersion: 4, AppliedAtMs: 1000, ExpiresAtMs: 200000}
	hints, err := changeHints(row, pending, 3, 1100)
	if err != nil || len(hints) != 2 {
		t.Fatal(err)
	}
	for _, h := range hints {
		if h.UserId == 7 {
			if h.EventType != "contact.changed" {
				t.Fatal("applicant should only refresh")
			}
			continue
		}
		m, err := notificationEvent(h)
		if err != nil || m.EventType != "contact.requested" {
			t.Fatal(err)
		}
		p := new(pb.NotificationHint)
		if err = proto.Unmarshal(m.Payload, p); err != nil || !pendingRequest(row, p, 1100) || pendingRequest(row, p, 122000) {
			t.Fatal("invalid request lifetime")
		}
		row.ApplicationVersion++
		if pendingRequest(row, p, 1100) {
			t.Fatal("stale version")
		}
		row.ApplicationVersion--
		row.State = accepted
		if pendingRequest(row, p, 1100) {
			t.Fatal("already accepted")
		}
		row.State = pending
	}
	again, err := changeHints(row, pending, 4, 1200)
	if err != nil {
		t.Fatal(err)
	}
	for _, h := range again {
		if h.EventType != "contact.changed" {
			t.Fatal("same version duplicated")
		}
	}
}
