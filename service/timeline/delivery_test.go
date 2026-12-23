package timeline

import (
	"testing"
	"time"

	"github.com/nyan233/airim/service/timeline/client/model"
)

func TestQueuedNotificationReferences(t *testing.T) {
	q := (&Server{now: time.Now}).query(t.Context(), nil, 42)
	for _, tc := range []struct {
		kind               string
		recipient          int64
		post, notification string
	}{
		{"timeline.settings.changed", 42, "", ""},
		{"timeline.notifications.changed", 42, "", ""},
		{"timeline.feed.changed", 0, "post", ""},
		{"timeline.invalidated", 0, "post", ""},
		{"timeline.invalidated", 8, "", ""},
		{like, 42, "post", "like-id"},
		{comment, 42, "post", "comment-id"},
	} {
		if err := q.queue(tc.kind, tc.recipient, 42, tc.post, tc.notification); err != nil {
			t.Fatal(err)
		}
		row := q.hints[len(q.hints)-1]
		m, err := notificationEvent(row)
		if err != nil {
			t.Fatal(err)
		}
		out, err := decodeNotification(m)
		row.DueAtMs = 0
		if err != nil || *out != row || out.EventId == "" {
			t.Fatal(row, out, err)
		}
	}
	// A broken targeted hint must never turn into a friend-list fanout.
	for _, row := range []model.Outbox{
		{EventType: like, AuthorId: 42, NotificationId: "id"},
		{EventType: "timeline.settings.changed", AuthorId: 42},
		{EventType: "timeline.feed.changed", AuthorId: 42},
		{EventType: "unknown", AuthorId: 42},
	} {
		m, _ := notificationEvent(row)
		if _, err := decodeNotification(m); err == nil {
			t.Fatal("accepted invalid notification", row)
		}
	}
}
