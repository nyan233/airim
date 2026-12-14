package core

import (
	"context"
	"errors"
	"testing"

	clientpb "github.com/nyan233/airim/client/pb"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	pb "github.com/nyan233/airim/service/timeline/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestTimelineRevalidation(t *testing.T) {
	ctx := t.Context()
	store := NewMemoryStore()
	var fail, expired bool
	var fetches int
	var switchAccount func()
	r := testRuntime(t, store, func(_ context.Context, req proto.Message, route string) (proto.Message, error) {
		switch route {
		case "user/Login":
			a := testSession()
			if req.(interface{ GetAccount() string }).GetAccount() == "other" {
				a.SessionToken = "new"
				a.Profile.Id++
			}
			return a, nil
		case "timeline/ListNotifications":
			return &pb.NotificationsResponse{LatestSeq: 2, NextSeq: 2, UnreadCount: 1, ReadThrough: 1}, nil
		case "timeline/GetSettings":
			return &pb.SettingsResponse{Version: 1}, nil
		case "timeline/ListFeed":
			fetches++
			if fail {
				return nil, context.DeadlineExceeded
			}
			if switchAccount != nil {
				switchAccount()
			}
			p := &pb.Post{PostId: "friend", VisibleUntilMs: 100000}
			if expired {
				p.VisibleUntilMs = 10
			}
			return &pb.FeedResponse{ServerNowMs: 10, Posts: []*pb.Post{p}}, nil
		default:
			t.Fatalf("unexpected %s", route)
			return nil, nil
		}
	})
	must := func(err error) {
		t.Helper()
		if err != nil {
			t.Fatal(err)
		}
	}
	must(r.Login(ctx, "author", "password"))
	event, err := proto.Marshal(&mqttpb.Notification{SchemaVersion: 1, EventType: "timeline.liked", EventId: "one"})
	must(err)
	for range 2 {
		_, err = r.handleNotification(ctx, "session", event)
		must(err)
	}
	s := r.Snapshot().GetTimeline()
	if fetches != 1 || len(s.GetFeed().GetPosts()) != 1 || s.UnreadCount != 1 || s.ReadThrough != 1 {
		t.Fatal("unexpected duplicate or lost event")
	}
	raw, err := store.Load()
	must(err)
	saved := &clientpb.RuntimeState{}
	must(proto.Unmarshal(raw, saved))
	if saved.GetTimeline().GetFeed() != nil || saved.GetTimeline().GetSyncedSeq() != 2 {
		t.Fatal("invalid persisted projection")
	}
	r.SetActive(false)
	r.SetActive(true)
	if r.Snapshot().Timeline != nil {
		t.Fatal("unverified feed after resume")
	}
	expired = true
	must(r.RefreshTimeline(ctx))
	if len(r.Snapshot().GetTimeline().GetFeed().GetPosts()) != 0 {
		t.Fatal("expired item displayed")
	}
	expired = false
	must(r.RefreshTimeline(ctx))
	fail = true
	if !errors.Is(r.RefreshTimeline(ctx), context.DeadlineExceeded) || r.Snapshot().Timeline != nil {
		t.Fatal("cached feed after policy failure")
	}
	fail = false
	switchAccount = func() { must(r.Login(ctx, "other", "password")) }
	if !errors.Is(r.RefreshTimeline(ctx), context.Canceled) || r.Snapshot().OwnerId != 101 || r.cloneState().Timeline != nil {
		t.Fatal("stale response survived account switch")
	}
	if _, err := r.Invoke(ctx, &pb.ListFeedRequest{SessionToken: "session"}, "timeline/ListFeed"); !errors.Is(err, ErrNoSession) {
		t.Fatal("accepted former session", err)
	}
}
