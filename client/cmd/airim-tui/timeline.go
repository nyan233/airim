package main

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/nyan233/airim/client/core"
	clientpb "github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/infra/rpc/rpcerror"
	pb "github.com/nyan233/airim/service/timeline/client/pb"
	"google.golang.org/protobuf/proto"
)

const timelineHelp = `/tl feed | mine | user USER_ID | next | get POST
/tl text TEXT | link URL [CAPTION] | preview URL [CAPTION]
/tl upload FILE | cover IMAGE | upload-video COVER_ID FILE
/tl images IMAGE_ID[,ID...] [TEXT] | video VIDEO_ID MS COVER_ID_OR_- [CAPTION]
/tl save POST RESOURCE FILE | revoke POST | retry | discard
/tl like POST | unlike POST | comment POST TEXT | likes POST | comments POST
/tl inbox [BEFORE_SEQ] | read | check POST
/tl window [3d|7d|1m|6m|all VERSION] | allow USER_ID [yes|no VERSION]`

type timelineCLI struct {
	owner       int64
	lastRead    int64
	nextMethod  string
	next        proto.Message
	retryMethod string
	retry       proto.Message
}

func (t *terminal) timelineCommand(ctx context.Context, line string) error {
	state := t.runtime.Snapshot()
	d := &t.timeline
	if d.owner != state.OwnerId {
		*d = timelineCLI{owner: state.OwnerId}
	}
	cmd, arg, _ := strings.Cut(strings.TrimSpace(line), " ")
	arg = strings.TrimSpace(arg)
	if cmd == "" || cmd == "help" {
		t.out(timelineHelp)
		return nil
	}
	if state.OwnerId == 0 {
		return core.ErrNoSession
	}
	first, rest, _ := strings.Cut(arg, " ")
	number, parseErr := strconv.ParseInt(first, 10, 64)
	if cmd == "upload" || cmd == "cover" || cmd == "upload-video" {
		if cmd == "upload-video" {
			if rest == "" || first == "" {
				return errors.New("usage: /tl upload-video COVER_ID FILE")
			}
			return t.uploadTimeline(ctx, rest, "file", first)
		}
		purpose := "file"
		if cmd == "cover" {
			purpose = "cover"
		}
		return t.uploadTimeline(ctx, arg, purpose, "")
	}
	if cmd == "save" {
		return t.saveTimeline(ctx, first, rest)
	}
	if cmd == "discard" {
		d.retry = nil
		t.out("Pending request discarded locally. Check the server before resubmitting.")
		return nil
	}
	if cmd == "retry" {
		if d.retry == nil {
			return errors.New("no pending timeline operation")
		}
		return t.runTimeline(ctx, d.retryMethod, d.retry)
	}
	if cmd == "next" {
		if d.next == nil {
			return errors.New("no next page")
		}
		return t.runTimeline(ctx, d.nextMethod, d.next)
	}
	var nonce [16]byte
	if _, err := rand.Read(nonce[:]); err != nil {
		return err
	}
	id := fmt.Sprintf("%x", nonce)
	var content pb.PostContent
	switch cmd {
	case "feed":
		return t.runTimeline(ctx, "ListFeed", &pb.ListFeedRequest{Limit: 10})
	case "mine", "user":
		if cmd == "mine" {
			number = state.OwnerId
		} else if parseErr != nil || number <= 0 {
			return errors.New("usage: /tl user USER_ID")
		}
		return t.runTimeline(ctx, "ListUserPosts", &pb.ListUserPostsRequest{AuthorId: number, Limit: 10})
	case "text", "images":
		v := &pb.ImageText{Text: arg}
		if cmd == "images" {
			v.ImageIds = strings.Split(first, ",")
			v.Text = rest
		}
		content.Body = &pb.PostContent_ImageText{ImageText: v}
	case "link", "preview":
		v := &pb.Link{Url: first, Caption: rest}
		if cmd == "preview" {
			p, err := core.PreviewLink(&clientpb.LinkPreviewRequest{Url: first})
			if err == nil {
				v.Title, v.Description, v.LogoPng = p.Title, p.Description, p.LogoPng
			} else {
				t.out("Preview unavailable. Sharing the original URL.")
			}
		}
		content.Body = &pb.PostContent_Link{Link: v}
	case "video":
		duration, remaining, _ := strings.Cut(rest, " ")
		cover, caption, _ := strings.Cut(remaining, " ")
		ms, err := strconv.ParseInt(duration, 10, 64)
		if err != nil || ms <= 0 || cover == "" {
			return errors.New("usage: /tl video VIDEO_ID MS COVER_ID_OR_- [CAPTION]")
		}
		if cover == "-" {
			cover = ""
		}
		content.Body = &pb.PostContent_Video{Video: &pb.Video{VideoId: first, DurationMs: ms, CoverId: cover, Caption: caption}}
	case "get":
		return t.runTimeline(ctx, "GetPost", &pb.GetPostRequest{PostId: arg})
	case "check":
		return t.runTimeline(ctx, "CheckVisibility", &pb.CheckVisibilityRequest{PostIds: []string{arg}})
	case "revoke":
		return t.runTimeline(ctx, "RevokePost", &pb.RevokePostRequest{PostId: arg, RequestId: id})
	case "like", "unlike":
		return t.runTimeline(ctx, "SetLike", &pb.SetLikeRequest{RequestId: id, PostId: arg, Liked: cmd == "like"})
	case "comment":
		return t.runTimeline(ctx, "AddComment", &pb.AddCommentRequest{RequestId: id, PostId: first, Text: rest})
	case "likes", "comments":
		method := "ListLikes"
		if cmd == "comments" {
			method = "ListComments"
		}
		return t.runTimeline(ctx, method, &pb.ListInteractionsRequest{PostId: arg, Limit: 10})
	case "inbox":
		if arg == "" {
			number = 1<<63 - 1
		} else if parseErr != nil || number <= 0 {
			return errors.New("invalid inbox position")
		}
		return t.runTimeline(ctx, "ListNotifications", &pb.ListNotificationsRequest{BeforeSeq: number, Limit: 20})
	case "read":
		if d.lastRead == 0 {
			return errors.New("open /tl inbox first")
		}
		return t.runTimeline(ctx, "MarkNotificationsRead", &pb.MarkNotificationsReadRequest{ThroughSeq: d.lastRead, RequestId: id})
	case "window":
		if arg == "" {
			return t.runTimeline(ctx, "GetSettings", &pb.SettingsRequest{})
		}
		windows := map[string]pb.VisibilityWindow{"3d": 1, "7d": 2, "1m": 3, "6m": 4, "all": 5}
		version, err := strconv.ParseInt(rest, 10, 64)
		if err != nil || windows[first] == 0 {
			return errors.New("read /tl window, then supply a range and its version")
		}
		return t.runTimeline(ctx, "SetSettings", &pb.SetSettingsRequest{RequestId: id, ExpectedVersion: version, VisibilityWindow: windows[first]})
	case "allow":
		if parseErr != nil || number <= 0 {
			return errors.New("provide a friend ID")
		}
		if rest == "" {
			return t.runTimeline(ctx, "GetPeerPermission", &pb.PeerPermissionRequest{PeerId: number})
		}
		choice, raw, _ := strings.Cut(rest, " ")
		version, err := strconv.ParseInt(raw, 10, 64)
		if err != nil || (choice != "yes" && choice != "no") {
			return errors.New("provide yes or no and the current permission version")
		}
		return t.runTimeline(ctx, "SetPeerPermission", &pb.SetPeerPermissionRequest{RequestId: id, PeerId: number, ExpectedVersion: version, AllowView: proto.Bool(choice == "yes")})
	default:
		return errors.New(timelineHelp)
	}
	return t.runTimeline(ctx, "PublishPost", &pb.PublishPostRequest{RequestId: id, Content: &content})
}

func (t *terminal) runTimeline(ctx context.Context, method string, req proto.Message) error {
	d := &t.timeline
	_, write := req.(interface{ GetRequestId() string })
	if write {
		if d.retry != nil && d.retry != req {
			return errors.New("use /tl retry or /tl discard before another write")
		}
		d.retryMethod, d.retry = method, req
	}
	res, err := t.runtime.Invoke(ctx, req, "timeline/"+method)
	if err != nil {
		status := core.ErrorStatus(err)
		if write && (status.Source == "timeline" || status.Source == "media" || status.Source == "user") && rpcerror.IsBusiness(status.Code) {
			d.retry = nil
		}
		if write && d.retry != nil {
			t.out("Write not confirmed. Use /tl retry to reuse the request ID.")
		}
		return err
	}
	if write {
		d.retry = nil
	}
	switch v := res.(type) {
	case *pb.SettingsResponse:
		t.out(fmt.Sprintf("%s · version %d", v.VisibilityWindow, v.Version))
	case *pb.PermissionResponse:
		t.out(fmt.Sprintf("Allow %d: %t · version %d", v.PeerId, v.AllowView, v.Version))
	case *pb.VisibilityResponse:
		for _, p := range v.Posts {
			t.out(fmt.Sprintf("%s visible=%t", visible(p.Id), p.Visible))
		}
	case *pb.FeedResponse:
		d.next = nil
		if len(v.Posts) == 0 {
			t.out("No visible posts.")
		}
		for _, p := range v.Posts {
			t.printPost(p)
		}
		if v.NextCursor != "" {
			d.nextMethod = method
			if u, ok := req.(*pb.ListUserPostsRequest); ok {
				d.next = &pb.ListUserPostsRequest{AuthorId: u.AuthorId, Cursor: v.NextCursor, Limit: 10}
			} else {
				d.next = &pb.ListFeedRequest{Cursor: v.NextCursor, Limit: 10}
			}
			t.out("/tl next")
		}
	case *pb.PostResponse:
		t.printPost(v.Post)
	case *pb.InteractionResponse:
		if v.Comment != nil {
			t.out("Comment " + v.Comment.CommentId)
		} else {
			t.out(fmt.Sprintf("Liked: %t", v.Liked))
		}
	case *pb.InteractionsResponse:
		d.next = nil
		if len(v.Items) == 0 {
			t.out("No visible interactions.")
		}
		for _, i := range v.Items {
			t.out(fmt.Sprintf("%d · %s %s", i.ActorId, i.CommentId, visible(i.Text)))
		}
		if v.NextCursor != "" {
			d.nextMethod = method
			d.next = &pb.ListInteractionsRequest{PostId: req.(*pb.ListInteractionsRequest).PostId, Cursor: v.NextCursor, Limit: 10}
			t.out("/tl next")
		}
	case *pb.NotificationsResponse:
		t.out(fmt.Sprintf("Moments · %d unread · read through %d", v.UnreadCount, v.ReadThrough))
		if method == "ListNotifications" {
			if req.(*pb.ListNotificationsRequest).BeforeSeq == 1<<63-1 {
				d.lastRead = v.LatestSeq
			}
			for _, n := range v.Notifications {
				t.out(fmt.Sprintf("#%d %s · user %d · post %s %s", n.Seq, n.EventType, n.ActorId, n.PostId, n.CommentId))
			}
			if v.HasMore {
				t.out(fmt.Sprintf("/tl inbox %d", v.NextSeq))
			}
		}
	}
	return nil
}

func (t *terminal) printPost(p *pb.Post) {
	if p.RevokedAtMs > 0 {
		t.out("Revoked " + p.PostId)
		return
	}
	line := fmt.Sprintf("%s · user %d · %s · %d likes · %d comments", p.PostId, p.AuthorId, time.UnixMilli(p.PublishedAtMs).Format(time.RFC3339), p.LikeCount, p.CommentCount)
	if p.Liked {
		line += " · liked"
	}
	if p.VisibleUntilMs != 0 {
		line += " · until " + time.UnixMilli(p.VisibleUntilMs).Format(time.RFC3339)
	}
	t.out(line)
	switch {
	case p.Content.GetImageText() != nil:
		v := p.Content.GetImageText()
		t.out(visible(strings.TrimSpace(v.Text + " " + strings.Join(v.ImageIds, " "))))
	case p.Content.GetLink() != nil:
		v := p.Content.GetLink()
		u, err := url.Parse(v.Url)
		if err == nil {
			t.out(visible(strings.Join([]string{v.Caption, u.Hostname(), v.Url, v.Title, v.Description}, " ")))
		}
	case p.Content.GetVideo() != nil:
		v := p.Content.GetVideo()
		t.out(visible(fmt.Sprintf("%s · video %s · %dms · cover %s", v.Caption, v.VideoId, v.DurationMs, v.CoverId)))
	}
}
