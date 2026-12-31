package core

import (
	"sync"
	"testing"
	"time"

	pb "github.com/nyan233/airim/client/pb"
	contact "github.com/nyan233/airim/client/pb/contact"
	message "github.com/nyan233/airim/client/pb/message"
	timeline "github.com/nyan233/airim/client/pb/timeline"
	"google.golang.org/protobuf/proto"
)

func TestSnapshotEncodingPreservesPublishedRecords(t *testing.T) {
	now := time.Now()
	r := &Runtime{
		active: true, timelineReady: true,
		state: &pb.RuntimeState{
			OwnerId: 100, Session: testSession(),
			Applications:       []*contact.Contact{{PeerId: 1, ExpiresAtMs: 1}, {PeerId: 2, ExpiresAtMs: now.Add(time.Hour).UnixMilli()}},
			DismissedGreetings: []*pb.GreetingDismissal{{OwnerId: 99}, {OwnerId: 100, PeerId: 42}},
			Conversations:      []*pb.ConversationState{{PeerId: 42, Messages: []*message.Entry{{MsgId: 1, RevokedAtMs: 17}, {MsgId: 2}}}},
			Timeline:           &pb.TimelineState{CheckedAtMs: now.UnixMilli()},
		},
		timelineFeed: &timeline.FeedResponse{ServerNowMs: 10, Posts: []*timeline.Post{{PostId: "gone", VisibleUntilMs: 5}, {PostId: "live"}}},
	}
	r.state.ProtoReflect().SetUnknown([]byte{0xa0, 0x06, 0x07})
	for _, mode := range []string{"signed in", "background", "signed out"} {
		t.Run(mode, func(t *testing.T) {
			if mode == "background" {
				r.active = false
			}
			if mode == "signed out" {
				r.state.Session = nil
			}
			before := proto.CloneOf(r.state)
			feed := proto.CloneOf(r.timelineFeed)
			want := r.Snapshot()
			encoded, err := r.SnapshotAny()
			if err != nil {
				t.Fatal(err)
			}
			got := new(pb.RuntimeState)
			if err = encoded.UnmarshalTo(got); err != nil {
				t.Fatal(err)
			}
			if !proto.Equal(got, want) {
				t.Fatal("wire snapshot differs from public snapshot")
			}
			if mode == "signed in" {
				if len(got.Applications) != 1 || len(got.DismissedGreetings) != 1 || len(got.GetTimeline().GetFeed().GetPosts()) != 1 || got.Conversations[0].Messages[0].RevokedAtMs != 17 {
					t.Fatal("incorrect snapshot projection")
				}
				want.Conversations[0].Messages[0].MsgId = 42
				got.Applications[0].PeerId = 9
			} else if got.Timeline != nil {
				t.Fatal("inactive timeline visible")
			}
			if mode == "signed out" && (got.OwnerId != 0 || len(got.Conversations) > 0 || len(got.Applications) > 0 || len(got.DismissedGreetings) > 0) {
				t.Fatal("signed-out cache visible")
			}
			if !proto.Equal(before, r.state) || !proto.Equal(feed, r.timelineFeed) {
				t.Fatal("snapshot filtering changed shared data")
			}
		})
	}
}

func TestSnapshotEncodingDuringPublication(t *testing.T) {
	r := &Runtime{state: &pb.RuntimeState{Session: testSession()}}
	var wg sync.WaitGroup
	for range 4 {
		wg.Go(func() {
			for range 100 {
				payload, err := r.SnapshotAny()
				if err != nil {
					t.Error(err)
					return
				}
				state := new(pb.RuntimeState)
				if err = payload.UnmarshalTo(state); err != nil {
					t.Error(err)
					return
				}
				if len(state.Conversations) > 0 && state.Conversations[0].Messages[0].MsgId != state.Conversations[0].Cursor {
					t.Error("mixed published states")
					return
				}
			}
		})
	}
	for i := int64(1); i <= 100; i++ {
		r.mu.Lock()
		r.state = &pb.RuntimeState{Session: testSession(), Conversations: []*pb.ConversationState{{Cursor: i, Messages: []*message.Entry{{MsgId: i}}}}}
		r.mu.Unlock()
	}
	wg.Wait()
}
