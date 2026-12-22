package message

import (
	"context"
	"errors"
	"slices"
	"testing"
	"time"

	botpb "github.com/nyan233/airim/service/bot/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
)

type botPublisherFunc func(context.Context, *botpb.PublishMessageRequest) (*botpb.PublishMessageResponse, error)

func (fn botPublisherFunc) PublishMessage(ctx context.Context, r *botpb.PublishMessageRequest) (*botpb.PublishMessageResponse, error) {
	return fn(ctx, r)
}

func TestPublishBotAfterCommit(t *testing.T) {
	t.Setenv("AIRIM_BOT_EVENTS", "on")
	event := &pb.BotEvent{SenderId: 1, GroupId: "team", MsgId: 9}
	content := &pb.MessageContent{Body: &pb.MessageContent_RichText{RichText: &pb.RichTextContent{Nodes: []*pb.RichTextNode{
		{Text: "hello"}, {MentionUserId: 2}, {MentionUserId: 3},
	}}}}
	calls := 0
	s := &Server{bots: botPublisherFunc(func(ctx context.Context, r *botpb.PublishMessageRequest) (*botpb.PublishMessageResponse, error) {
		calls++
		if until, ok := ctx.Deadline(); !ok || time.Until(until) > 2*time.Second || ctx.Err() != nil {
			t.Fatalf("expected an independent bounded timeout: %v", ctx.Err())
		}
		if r.Event != event || r.Kind != botpb.PublishMessageRequest_NEW || !slices.Equal(r.MentionedUserIds, []int64{2, 3}) {
			t.Fatalf("invalid reference: %v", r)
		}
		return nil, errors.New("unavailable")
	})}
	ctx, cancel := context.WithCancel(t.Context())
	cancel()
	s.publishBot(ctx, botpb.PublishMessageRequest_NEW, event, content)
	s.publishBot(ctx, botpb.PublishMessageRequest_NEW, nil, content)
	t.Setenv("AIRIM_BOT_EVENTS", "off")
	s.publishBot(ctx, botpb.PublishMessageRequest_NEW, event, content)
	if calls != 1 {
		t.Fatalf("bot calls=%d", calls)
	}
}
