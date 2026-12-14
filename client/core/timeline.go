package core

import (
	"context"
	"errors"
	"slices"
	"time"

	clientpb "github.com/nyan233/airim/client/pb"
	pb "github.com/nyan233/airim/service/timeline/client/pb"
	"google.golang.org/protobuf/proto"
)

// The durable cursor belongs to one account and device. Hide every cached
// projection until the latest policy and inbox have been fetched successfully.
func (r *Runtime) invalidateTimelineLocked() {
	r.timelineGeneration++
	r.timelineReady = false
	r.timelineFeed = nil
	if r.started {
		r.emitLocked(&clientpb.RuntimeEvent{Kind: clientpb.EventKind_TIMELINE_CHANGED})
	}
}

func (r *Runtime) invalidateTimeline(token string) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if r.state.GetSession().GetSessionToken() == token {
		r.invalidateTimelineLocked()
	}
}

func timelineDeadline(feed *pb.FeedResponse, checked int64) int64 {
	var earliest int64
	for _, p := range feed.GetPosts() {
		if p.VisibleUntilMs <= 0 {
			continue
		}
		deadline := checked + (p.VisibleUntilMs - feed.ServerNowMs)
		if earliest == 0 || deadline < earliest {
			earliest = deadline
		}
	}
	return earliest
}

func (r *Runtime) timelineSnapshotLocked(state *clientpb.RuntimeState) {
	if !r.active || !r.timelineReady || state.GetSession().GetExpiresAt() <= time.Now().Unix() {
		state.Timeline = nil
		return
	}
	if state.Timeline == nil {
		return
	}
	feed := proto.CloneOf(r.timelineFeed)
	now := time.Now().UnixMilli()
	if feed != nil {
		feed.Posts = slices.DeleteFunc(feed.Posts, func(p *pb.Post) bool {
			return p.VisibleUntilMs > 0 && now-state.Timeline.CheckedAtMs >= p.VisibleUntilMs-feed.ServerNowMs
		})
	}
	state.Timeline.Feed = feed
}

// RefreshTimeline revalidates the feed and inbox without marking anything read.
func (r *Runtime) RefreshTimeline(ctx context.Context) error {
	return r.refreshTimeline(ctx, "", "", false)
}

func (r *Runtime) refreshTimeline(ctx context.Context, expected, eventID string, invalidate bool) error {
	r.timelineRefresh.Lock()
	defer r.timelineRefresh.Unlock()
	r.mu.Lock()
	token := r.state.GetSession().GetSessionToken()
	if token == "" || !r.active || (expected != "" && token != expected) {
		r.mu.Unlock()
		return context.Canceled
	}
	old := r.state.Timeline
	if eventID != "" && slices.Contains(old.GetEventIds(), eventID) {
		r.mu.Unlock()
		return nil
	}
	if invalidate {
		r.invalidateTimelineLocked()
	}
	generation := r.timelineGeneration
	r.mu.Unlock()

	next, feed, err := r.pullTimeline(ctx, token, old)
	if err != nil {
		r.invalidateTimeline(token)
		return err
	}
	if eventID != "" {
		next.EventIds = append(next.EventIds, eventID)
		if len(next.EventIds) > 128 {
			next.EventIds = next.EventIds[1:]
		}
	}
	return r.operation(ctx, func(ctx context.Context, state *clientpb.RuntimeState) error {
		if state.GetSession().GetSessionToken() != token {
			return context.Canceled
		}
		r.mu.Lock()
		current := r.active && r.timelineGeneration == generation
		r.mu.Unlock()
		if !current {
			return context.Canceled
		}
		state.Timeline = next
		if err := r.commit(state); err != nil {
			return err
		}
		r.mu.Lock()
		defer r.mu.Unlock()
		if !r.active || generation != r.timelineGeneration {
			return context.Canceled
		}
		r.timelineReady = true
		r.timelineFeed = feed
		r.emitLocked(&clientpb.RuntimeEvent{Kind: clientpb.EventKind_TIMELINE_CHANGED})
		return nil
	})
}

func (r *Runtime) pullTimeline(ctx context.Context, token string, old *clientpb.TimelineState) (*clientpb.TimelineState, *pb.FeedResponse, error) {
	next := &clientpb.TimelineState{SyncedSeq: old.GetSyncedSeq(), EventIds: slices.Clone(old.GetEventIds())}
	// Keep a bounded recent inbox. Re-fetch its newest page even if there are
	// no new sequence numbers, since an old like can disappear independently.
	for {
		page, err := invoke[*pb.NotificationsResponse](ctx, r, "timeline/ListNotifications", &pb.ListNotificationsRequest{SessionToken: token, AfterSeq: next.SyncedSeq, Limit: 50})
		if err != nil {
			return nil, nil, err
		}
		if page.NextSeq < next.SyncedSeq || page.HasMore && page.NextSeq == next.SyncedSeq {
			return nil, nil, errors.New("invalid timeline notification cursor")
		}
		next.SyncedSeq = page.NextSeq
		if !page.HasMore {
			break
		}
	}
	recent, err := invoke[*pb.NotificationsResponse](ctx, r, "timeline/ListNotifications", &pb.ListNotificationsRequest{SessionToken: token, BeforeSeq: next.SyncedSeq + 1, Limit: 50})
	if err != nil {
		return nil, nil, err
	}
	next.Notifications, next.UnreadCount, next.ReadThrough = recent.Notifications, recent.UnreadCount, recent.ReadThrough
	next.Settings, err = invoke[*pb.SettingsResponse](ctx, r, "timeline/GetSettings", &pb.SettingsRequest{SessionToken: token})
	if err != nil {
		return nil, nil, err
	}
	next.CheckedAtMs = time.Now().UnixMilli()
	feed, err := invoke[*pb.FeedResponse](ctx, r, "timeline/ListFeed", &pb.ListFeedRequest{SessionToken: token, Limit: 20})
	return next, feed, err
}
