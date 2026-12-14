//go:build integration

package core_test

import (
	"bytes"
	"errors"
	"fmt"
	"image"
	"image/png"
	"os"
	"testing"
	"time"

	"github.com/nyan233/airim/client/core"
	contact "github.com/nyan233/airim/service/contact/client/pb"
	media "github.com/nyan233/airim/service/media/client/pb"
	pb "github.com/nyan233/airim/service/timeline/client/pb"
	user "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

// Four independent users, plus a second device for the author. All calls use
// the public gateway, including the actual media chunk and MQTT paths.
func TestTimelineJourney(t *testing.T) {
	ctx := t.Context()
	must := func(err error) {
		t.Helper()
		if err != nil {
			t.Fatal(err)
		}
	}
	g, err := core.NewGateway(os.Getenv("AIRIM_TEST_GATEWAY_URL"))
	must(err)
	codes := invitationCodes(t, 4)
	nonce := time.Now().UnixNano()
	device := func(i int, login bool) *core.Runtime {
		t.Helper()
		r, err := core.NewRuntime(g, core.NewMemoryStore())
		must(err)
		t.Cleanup(func() { r.Close() })
		account := fmt.Sprintf("moment_%x_%d", nonce, i)
		if login {
			must(r.Login(ctx, account, "test-password"))
		} else {
			must(r.Register(ctx, account, "test-password", account, codes[i]))
		}
		return r
	}
	a, b, c, d := device(0, false), device(1, false), device(2, false), device(3, false)
	other := device(0, true)
	id := func(r *core.Runtime) int64 { return r.Snapshot().OwnerId }
	call := func(r *core.Runtime, route string, req proto.Message) proto.Message {
		t.Helper()
		out, err := r.Invoke(ctx, req, route)
		if err != nil {
			t.Fatalf("%s: %v", route, err)
		}
		return out
	}
	denied := func(r *core.Runtime, route string, req proto.Message, want pb.ErrorCode) {
		t.Helper()
		_, err := r.Invoke(ctx, req, route)
		var te *core.TimelineError
		if !errors.As(err, &te) || te.Code != want || te.Source != "timeline" {
			t.Fatalf("%s got %v, want %s", route, err, want)
		}
	}
	friends := func(x, y *core.Runtime) {
		t.Helper()
		rel, err := x.ApplyContact(ctx, id(x), id(y))
		must(err)
		call(y, "contact/Respond", &contact.RespondRequest{PeerId: id(x), ApplicationVersion: rel.ApplicationVersion, Accept: true})
	}
	friends(a, b)
	friends(a, c)
	friends(a, d)
	friends(b, c)
	unavailable := pb.ErrorCode_TIMELINE_POST_UNAVAILABLE
	text := func(key, body string) *pb.PublishPostRequest {
		return &pb.PublishPostRequest{RequestId: key, Content: &pb.PostContent{Body: &pb.PostContent_ImageText{ImageText: &pb.ImageText{Text: body}}}}
	}
	publish := func(r *core.Runtime, req *pb.PublishPostRequest) string {
		t.Helper()
		return call(r, "timeline/PublishPost", req).(*pb.PostResponse).Post.PostId
	}
	get := func(r *core.Runtime, key string) *pb.Post {
		t.Helper()
		return call(r, "timeline/GetPost", &pb.GetPostRequest{PostId: key}).(*pb.PostResponse).Post
	}
	first := publish(a, text("post", "hello"))
	if first != publish(other, text("post", "hello")) {
		t.Fatal("publish duplicated")
	}
	denied(a, "timeline/PublishPost", text("post", "different"), pb.ErrorCode_TIMELINE_IDEMPOTENCY_CONFLICT)
	denied(a, "timeline/PublishPost", text("empty", " "), pb.ErrorCode_TIMELINE_INVALID_ARGUMENT)
	denied(a, "timeline/PublishPost", &pb.PublishPostRequest{RequestId: "bad", Content: &pb.PostContent{Body: &pb.PostContent_Link{Link: &pb.Link{Url: "file:///tmp"}}}}, pb.ErrorCode_TIMELINE_INVALID_ARGUMENT)
	link := publish(a, &pb.PublishPostRequest{RequestId: "link", Content: &pb.PostContent{Body: &pb.PostContent_Link{Link: &pb.Link{Url: "https://example.org"}}}})
	if get(b, link).Content.GetLink().GetUrl() != "https://example.org" {
		t.Fatal("link without preview lost")
	}
	own := publish(b, text("post", "from b"))
	denied(d, "timeline/GetPost", &pb.GetPostRequest{PostId: own}, unavailable)
	window := func(value pb.VisibilityWindow, v int64, key string) *pb.SetSettingsRequest {
		return &pb.SetSettingsRequest{VisibilityWindow: value, ExpectedVersion: v, RequestId: key}
	}
	denied(a, "timeline/SetSettings", window(0, 0, "invalid"), pb.ErrorCode_TIMELINE_INVALID_ARGUMENT)
	call(a, "timeline/SetSettings", window(1, 0, "three"))
	denied(other, "timeline/SetSettings", window(2, 0, "stale"), pb.ErrorCode_TIMELINE_VERSION_CONFLICT)
	if call(other, "timeline/GetSettings", &pb.SettingsRequest{}).(*pb.SettingsResponse).Version != 1 {
		t.Fatal("settings not shared")
	}
	if p := get(b, first); p.VisibleUntilMs-p.PublishedAtMs != 72*time.Hour.Milliseconds() {
		t.Fatal("wrong deadline")
	}
	call(other, "timeline/SetSettings", window(2, 1, "seven"))
	if p := get(b, first); p.VisibleUntilMs-p.PublishedAtMs != 168*time.Hour.Milliseconds() {
		t.Fatal("changed publication origin")
	}
	if get(a, first).VisibleUntilMs != 0 || get(a, own).VisibleUntilMs != 0 {
		t.Fatal("wrong window owner")
	}
	page := call(b, "timeline/ListUserPosts", &pb.ListUserPostsRequest{AuthorId: id(a), Limit: 1}).(*pb.FeedResponse)
	if page.NextCursor == "" || len(page.Posts) != 1 {
		t.Fatal("missing cursor")
	}
	publish(a, text("after", "refresh only"))
	next := &pb.ListUserPostsRequest{AuthorId: id(a), Cursor: page.NextCursor}
	old := call(b, "timeline/ListUserPosts", next).(*pb.FeedResponse)
	remaining := first
	if page.Posts[0].PostId == first {
		remaining = link
	}
	if len(old.Posts) != 1 || old.Posts[0].PostId != remaining {
		t.Fatal("unstable pagination")
	}
	denied(c, "timeline/ListUserPosts", next, pb.ErrorCode_TIMELINE_INVALID_ARGUMENT)

	other.Start(ctx)
	wait := func(seq, unread int64) {
		t.Helper()
		timer := time.NewTimer(15 * time.Second)
		defer timer.Stop()
		for {
			s := other.Snapshot().Timeline
			if s != nil && s.SyncedSeq == seq && s.UnreadCount == unread {
				return
			}
			select {
			case <-timer.C:
				t.Fatalf("waiting for sync %d/%d, got %d/%d", seq, unread, s.GetSyncedSeq(), s.GetUnreadCount())
			case <-other.Events():
			}
		}
	}
	wait(0, 0)
	like := func(key string, yes bool) *pb.SetLikeRequest {
		return &pb.SetLikeRequest{PostId: first, Liked: yes, RequestId: key}
	}
	denied(a, "timeline/SetLike", like("self", true), pb.ErrorCode_TIMELINE_FORBIDDEN)
	call(b, "timeline/SetLike", like("one", true))
	wait(1, 1)
	call(b, "timeline/SetLike", like("two", true))
	call(b, "timeline/SetLike", like("off", false))
	call(b, "timeline/SetLike", like("one", true))
	wait(1, 0)
	if get(a, first).LikeCount != 0 {
		t.Fatal("late retry recreated like")
	}
	comment := &pb.AddCommentRequest{PostId: first, Text: "hi", RequestId: "comment"}
	for _, actor := range []*core.Runtime{b, c, d} {
		call(actor, "timeline/SetLike", like("new", true))
		saved := call(actor, "timeline/AddComment", comment)
		if !proto.Equal(saved, call(actor, "timeline/AddComment", comment)) {
			t.Fatal("comment duplicated")
		}
	}
	wait(7, 6)
	inbox := func() *pb.NotificationsResponse {
		return call(a, "timeline/ListNotifications", &pb.ListNotificationsRequest{}).(*pb.NotificationsResponse)
	}
	if n := inbox(); n.LatestSeq != 7 || n.UnreadCount != 6 || len(n.Notifications) != 6 {
		t.Fatal("invalid inbox")
	}
	must(a.RefreshTimeline(ctx))
	if s := a.Snapshot(); len(s.Conversations) != 0 || s.Timeline.UnreadCount != 6 {
		t.Fatal("offline recovery changed chat or lost notifications")
	}
	call(a, "timeline/MarkNotificationsRead", &pb.MarkNotificationsReadRequest{ThroughSeq: 6, RequestId: "read"})
	call(a, "timeline/MarkNotificationsRead", &pb.MarkNotificationsReadRequest{ThroughSeq: 2, RequestId: "delayed"})
	wait(7, 1)
	denied(a, "timeline/MarkNotificationsRead", &pb.MarkNotificationsReadRequest{ThroughSeq: 8, RequestId: "ahead"}, pb.ErrorCode_TIMELINE_INVALID_ARGUMENT)
	if inbox().ReadThrough != 6 {
		t.Fatal("read position regressed")
	}
	check := func(r *core.Runtime, n int64) {
		t.Helper()
		if p := get(r, first); p.LikeCount != n || p.CommentCount != n {
			t.Fatalf("%d sees %d/%d, want %d", id(r), p.LikeCount, p.CommentCount, n)
		}
		for _, method := range []string{"ListLikes", "ListComments"} {
			cursor := ""
			var count int64
			for {
				items := call(r, "timeline/"+method, &pb.ListInteractionsRequest{PostId: first, Limit: 1, Cursor: cursor}).(*pb.InteractionsResponse)
				for _, item := range items.Items {
					if n == 1 && item.ActorId != id(r) {
						t.Fatal("hidden actor leaked")
					}
					count++
				}
				if items.NextCursor == "" {
					break
				}
				cursor = items.NextCursor
			}
			if count != n {
				t.Fatal("interaction count leaked")
			}
		}
	}
	check(a, 3)
	check(b, 2)
	check(d, 1)
	block := func(from, to *core.Runtime, on bool) {
		call(from, "user/SetConversationPreferences", &user.SetConversationPreferencesRequest{PeerId: id(to), Blocked: &on})
	}
	block(b, c, true)
	check(b, 1)
	check(c, 1)
	check(a, 3)
	block(c, b, true)
	block(b, c, false)
	check(b, 1)
	check(c, 1)
	block(c, b, false)
	check(b, 2)
	block(a, d, true)
	check(a, 2)
	if inbox().UnreadCount != 0 {
		t.Fatal("invalid alert remained unread")
	}
	block(a, d, false)
	check(a, 3)
	if inbox().UnreadCount != 0 {
		t.Fatal("unblocking resurrected old alerts")
	}

	var data bytes.Buffer
	must(png.Encode(&data, image.NewRGBA(image.Rect(0, 0, 5, 5))))
	upload := call(a, "media/BeginUpload", &media.BeginUploadRequest{RequestId: "test-image", Size: int64(data.Len()), Filename: "test.png", MediaType: "image/png", Mode: media.Mode_MODE_SERVER_ENCRYPTED}).(*media.UploadResponse)
	rid := upload.Asset.ResourceId
	picture := &pb.PublishPostRequest{RequestId: "picture", Content: &pb.PostContent{Body: &pb.PostContent_ImageText{ImageText: &pb.ImageText{ImageIds: []string{rid}}}}}
	if _, err := a.Invoke(ctx, picture, "timeline/PublishPost"); err == nil {
		t.Fatal("incomplete accepted")
	}
	call(a, "media/UploadChunk", &media.UploadChunkRequest{ResourceId: rid, Data: data.Bytes()})
	call(a, "media/CompleteUpload", &media.CompleteUploadRequest{ResourceId: rid})
	if _, err := b.Invoke(ctx, picture, "timeline/PublishPost"); err == nil {
		t.Fatal("foreign asset accepted")
	}
	denied(a, "timeline/PublishPost", &pb.PublishPostRequest{RequestId: "wrong-type", Content: &pb.PostContent{Body: &pb.PostContent_Video{Video: &pb.Video{VideoId: rid, DurationMs: 2000}}}}, pb.ErrorCode_TIMELINE_INVALID_ARGUMENT)
	photo := publish(a, picture)
	resource := &media.DownloadRequest{ResourceId: rid, PostId: photo}
	chunk := &media.DownloadChunkRequest{Resource: resource}
	if !bytes.Equal(call(b, "media/DownloadChunk", chunk).(*media.ChunkResponse).Data, data.Bytes()) {
		t.Fatal("wrong chunk")
	}
	denied(a, "media/Get", &media.DownloadRequest{ResourceId: rid, PostId: first}, unavailable)
	if _, err := b.Invoke(ctx, &media.DownloadRequest{ResourceId: rid, PostId: photo, PeerId: id(a), MsgId: 1}, "media/Get"); err == nil {
		t.Fatal("mixed context accepted")
	}
	perm := func(v int64, on bool) *pb.SetPeerPermissionRequest {
		return &pb.SetPeerPermissionRequest{RequestId: fmt.Sprintf("allow%d", v), PeerId: id(b), AllowView: &on, ExpectedVersion: v}
	}
	denied(a, "timeline/SetPeerPermission", &pb.SetPeerPermissionRequest{PeerId: id(b), RequestId: "missing"}, pb.ErrorCode_TIMELINE_INVALID_ARGUMENT)
	call(a, "timeline/SetPeerPermission", perm(0, false))
	stale := perm(0, true)
	stale.RequestId = "stale"
	denied(other, "timeline/SetPeerPermission", stale, pb.ErrorCode_TIMELINE_VERSION_CONFLICT)
	if len(call(b, "timeline/ListUserPosts", next).(*pb.FeedResponse).Posts) > 0 {
		t.Fatal("cursor bypassed permission")
	}
	denied(b, "timeline/GetPost", &pb.GetPostRequest{PostId: first}, unavailable)
	denied(b, "timeline/AddComment", comment, unavailable)
	denied(b, "media/DownloadChunk", chunk, unavailable)
	get(a, own)
	block(b, a, true)
	denied(a, "timeline/GetPost", &pb.GetPostRequest{PostId: own}, unavailable)
	call(a, "timeline/SetPeerPermission", perm(1, true))
	denied(b, "media/Get", resource, unavailable)
	block(b, a, false)
	call(a, "timeline/SetPeerPermission", perm(2, false))
	call(a, "contact/Remove", &contact.PeerRequest{PeerId: id(b)})
	denied(a, "timeline/GetPost", &pb.GetPostRequest{PostId: own}, unavailable)
	friends(a, b)
	denied(b, "media/Get", resource, unavailable)
	call(a, "timeline/SetPeerPermission", perm(3, true))
	get(b, photo)
	revoke := &pb.RevokePostRequest{PostId: photo, RequestId: "bye"}
	denied(b, "timeline/RevokePost", revoke, unavailable)
	once := call(a, "timeline/RevokePost", revoke)
	revoke.RequestId = "again"
	if !proto.Equal(once, call(a, "timeline/RevokePost", revoke)) {
		t.Fatal("revoke not idempotent")
	}
	denied(a, "media/Get", resource, unavailable)
	denied(b, "media/DownloadChunk", chunk, unavailable)
	visibility := call(b, "timeline/CheckVisibility", &pb.CheckVisibilityRequest{PostIds: []string{first, photo}}).(*pb.VisibilityResponse)
	if !visibility.Posts[0].Visible || visibility.Posts[1].Visible {
		t.Fatal("stale visibility")
	}
	call(a, "timeline/RevokePost", &pb.RevokePostRequest{PostId: first, RequestId: "revoke"})
	if len(inbox().Notifications) != 0 {
		t.Fatal("revoked inbox")
	}
}
