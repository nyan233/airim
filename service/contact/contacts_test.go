package contact

import (
	"testing"
	"time"

	"github.com/nyan233/airim/service/contact/client/model"
	"github.com/nyan233/airim/service/contact/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestActiveApplication(t *testing.T) {
	start := time.Date(2026, 1, 1, 10, 0, 0, 0, time.UTC).UnixMilli()
	end := time.Date(2026, 1, 16, 10, 0, 0, 0, time.UTC).UnixMilli()
	row := model.Pair{LowId: 9, HighId: 28}
	apply(&row, 9, start)
	if row.ExpiresAtMs != end || row.ApplicationVersion != 1 || row.RequestedBy != 9 {
		t.Fatal(row)
	}
	original := row
	for _, owner := range []int64{9, 28} {
		if apply(&row, owner, end-1) != nil || row != original {
			t.Fatal("active request overwritten")
		}
	}
	if apply(&row, 28, end) == nil || row.RequestedBy != 28 || row.ApplicationVersion != 2 || row.AppliedAtMs != end {
		t.Fatal(row)
	}
	row.State = declined
	if apply(&row, 28, end+1) == nil || row.ApplicationVersion != 3 {
		t.Fatal(row)
	}
	row.State = accepted
	if apply(&row, 9, row.ExpiresAtMs) != nil {
		t.Fatal("accepted pair replaced")
	}
}

func TestNotificationCompatibility(t *testing.T) {
	row := model.Outbox{UserId: 9, PeerId: 28, Id: "legacy"}
	legacy, err := contactNotification(row)
	if err != nil || legacy.EventType != "contact.changed" {
		t.Fatal(legacy, err)
	}
	row.Id, row.ApplicationVersion, row.AcceptedAtMs, row.EventType = "stable", 3, 100, "contact.accepted"
	n, err := contactNotification(row)
	again, _ := contactNotification(row)
	var hint pb.ContactAcceptedHint
	if err != nil || !proto.Equal(n, again) || n.SchemaVersion != 1 || n.EventId != "stable" || proto.Unmarshal(n.Payload, &hint) != nil || hint.PeerId != 28 || hint.ApplicationVersion != 3 || hint.AcceptedAtMs != 100 {
		t.Fatal(n, err)
	}
}
