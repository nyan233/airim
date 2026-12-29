//go:build integration

package contact

import (
	"errors"
	"fmt"
	"os"
	"strings"
	"sync"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	"github.com/nyan233/airim/service/contact/client/model"
	"github.com/nyan233/airim/service/contact/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

// Use an isolated database and user service. Capture committed MQ events
// without depending on the timing of a running delivery worker.
func TestApplicationTransactions(t *testing.T) {
	ctx := t.Context()
	codes := strings.Split(os.Getenv("AIRIM_TEST_INVITATION_CODES"), ",")
	users := os.Getenv("AIRIM_TEST_USER_ADDR")
	if len(codes) < 2 || users == "" || os.Getenv("AIRIM_TEST_POSTGRES") != "1" {
		t.Fatal("provide test database, user address and two invitations")
	}
	now := time.Now().Add(24 * time.Hour)
	orm, err := db.Open(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer orm.Close()
	bus := new(contactBus)
	s := &Server{notifications: mq.NewNotifications(bus, ServiceName, notificationEvent), db: orm, users: user.NewClient(users), now: func() time.Time { return now }}
	must := func(err error) {
		t.Helper()
		if err != nil {
			t.Fatal(err)
		}
	}
	must(s.migrate(ctx))
	signup := func(i int) *userpb.AuthResponse {
		u, err := s.users.Register(ctx, &userpb.RegisterRequest{Account: fmt.Sprintf("txn_%x_%d", now.UnixNano(), i), Password: "integration-password", InvitationCode: codes[i]})
		must(err)
		return u
	}
	a, b := signup(0), signup(1)
	x, y := a.Profile.Id, b.Profile.Id
	hints := func(id int64, want int) []model.Outbox {
		t.Helper()
		var rows []model.Outbox
		for _, event := range bus.events() {
			if event.PartitionKey != fmt.Sprint(id) {
				continue
			}
			row := model.Outbox{Id: event.EventId, UserId: id, EventType: event.EventType}
			if event.EventType == "contact.accepted" {
				var hint pb.ContactAcceptedHint
				must(proto.Unmarshal(event.Payload, &hint))
				row.PeerId, row.ApplicationVersion, row.AcceptedAtMs = hint.PeerId, hint.ApplicationVersion, hint.AcceptedAtMs
			}
			rows = append(rows, row)
		}
		if len(rows) != want {
			t.Fatalf("user %d has %d MQ events, want %d", id, len(rows), want)
		}
		return rows
	}
	expect := func(err error, code pb.ErrorCode) {
		t.Helper()
		var e *rpc.RemoteError
		if !errors.As(err, &e) || e.Source != "contact" || e.Code != int32(code) {
			t.Fatalf("got %v, want %v", err, code)
		}
	}
	submit := func(key string) *pb.Contact {
		t.Helper()
		resp, err := s.Apply(ctx, &pb.ApplyRequest{SessionToken: a.SessionToken, ContactId: y, RequestId: key})
		must(err)
		return resp.Contact
	}
	first := submit("one")
	now = time.UnixMilli(first.ExpiresAtMs - 1)
	if !proto.Equal(first, submit("two")) {
		t.Fatal("renewed before deadline")
	}
	reverse, err := s.Apply(ctx, &pb.ApplyRequest{SessionToken: b.SessionToken, ContactId: x, RequestId: "one"})
	must(err)
	if reverse.Contact.RequestedBy != x {
		t.Fatal("reversed application")
	}
	// Exercise the request-key conflict directly. Apply first looks up the
	// peer, and a fabricated ID would fail in User before this transaction.
	_, err = s.change(ctx, x, y+99999, "one", func(*model.Pair, int64) (db.Set, error) {
		t.Fatal("reused request reached mutation")
		return nil, nil
	})
	expect(err, pb.ErrorCode_CONTACT_CONFLICT)
	now = now.Add(time.Millisecond)
	respond := func(v int64, accept bool) error {
		_, err := s.Respond(ctx, &pb.RespondRequest{SessionToken: b.SessionToken, PeerId: x, ApplicationVersion: v, Accept: accept})
		return err
	}
	expect(respond(1, true), pb.ErrorCode_CONTACT_CONFLICT)
	expect(respond(1, false), pb.ErrorCode_CONTACT_CONFLICT)
	list, err := s.List(ctx, &pb.ListRequest{SessionToken: b.SessionToken, State: pb.State_STATE_PENDING})
	must(err)
	if len(list.Contacts) != 0 {
		t.Fatal("expired request still visible")
	}
	if submit("three").ApplicationVersion != 2 {
		t.Fatal("cannot reapply at deadline")
	}
	must(respond(2, false))
	must(respond(2, false))
	hints(x, 2)
	hints(y, 2)
	var wg sync.WaitGroup
	for i := range 8 {
		wg.Add(1)
		go func() {
			defer wg.Done()
			result, err := s.Apply(ctx, &pb.ApplyRequest{SessionToken: a.SessionToken, ContactId: y, RequestId: fmt.Sprintf("parallel-%d", i)})
			if err != nil || result.GetContact().GetApplicationVersion() != 3 {
				t.Errorf("parallel apply: %v %v", result, err)
			}
		}()
	}
	wg.Wait()
	if !proto.Equal(first, submit("one")) {
		t.Fatal("stale request did not return original result")
	}
	expect(respond(2, true), pb.ErrorCode_CONTACT_NOT_FOUND)
	block := func(blocked bool) {
		_, err := s.users.SetConversationPreferences(ctx, &userpb.SetConversationPreferencesRequest{SessionToken: a.SessionToken, PeerId: y, Blocked: &blocked})
		must(err)
	}
	block(true)
	expect(respond(3, true), pb.ErrorCode_CONTACT_FORBIDDEN)
	hints(x, 3)
	block(false)
	// A denied transition must never publish a hint.
	hints(x, 3)
	hints(y, 3)
	must(respond(3, true))
	must(respond(3, true))
	acceptedEvents := 0
	for _, row := range hints(x, 4) {
		if row.EventType == "contact.accepted" {
			acceptedEvents++
			if row.ApplicationVersion != 3 || row.AcceptedAtMs != now.UnixMilli() || row.PeerId != y {
				t.Fatal(row)
			}
		}
	}
	if acceptedEvents != 1 {
		t.Fatal("expected one acceptance")
	}
	requests := 0
	for _, row := range hints(y, 4) {
		switch row.EventType {
		case "contact.requested":
			requests++
		case "contact.changed":
		default:
			t.Fatal(row)
		}
	}
	if requests != 3 {
		t.Fatalf("expected three incoming versions, got %d", requests)
	}
	_, err = s.Remove(ctx, &pb.PeerRequest{SessionToken: b.SessionToken, PeerId: x})
	must(err)
	if !proto.Equal(first, submit("two")) || submit("four").ApplicationVersion != 4 {
		t.Fatal("request replay after removal")
	}
	if s.applications.Load() != 4 || s.declines.Load() != 1 || s.approvals.Load() != 1 || s.removals.Load() != 1 {
		t.Fatal("contact metrics must count only committed transitions")
	}
	// Simulate a pre-upgrade pending pair. A second startup must not move its deadline.
	_, err = s.db.Raw(ctx, "UPDATE contact_pairs SET applied_at_ms = 0, expires_at_ms = 0 WHERE record_key = ?", pairKey(x, y))
	must(err)
	must(s.migrate(ctx))
	migrated := now.UnixMilli()
	now = now.Add(time.Hour)
	must(s.migrate(ctx))
	current, err := s.Get(ctx, &pb.PeerRequest{SessionToken: a.SessionToken, PeerId: y})
	must(err)
	if current.Contact.AppliedAtMs != migrated || current.Contact.ExpiresAtMs != migrated+applicationTTL.Milliseconds() {
		t.Fatal(current)
	}
}

func TestContactApplicationMetrics(t *testing.T) {
	dbtest.Isolate(t)
	ctx := t.Context()
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	s.notifications = mq.NewNotifications(new(contactBus), ServiceName, notificationEvent)
	applyOnce := func(row *model.Pair, now int64) (db.Set, error) {
		return apply(row, 1, now), nil
	}
	for _, id := range []string{"first", "first", "no-change"} {
		if _, err := s.change(ctx, 1, 2, id, applyOnce); err != nil {
			t.Fatal(err)
		}
	}
	if _, err := s.change(ctx, 1, 3, "first", applyOnce); err == nil {
		t.Fatal("conflicting replay accepted")
	}
	if s.applications.Load() != 1 {
		t.Fatal("replays and no-op requests must not increment applications")
	}
}
