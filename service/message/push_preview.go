package message

import (
	"context"
	"fmt"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/nyan233/airim/service/message/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

// Take a display snapshot outside the write transaction. Profile failures
// must never prevent a send or change the text of an MQ redelivery.
func (s *Server) pushSenderName(ctx context.Context, id int64, kind pb.Kind) string {
	if !push.Enabled() || kind == pb.Kind_KIND_ENCRYPTED {
		return ""
	}
	lookup, cancel := context.WithTimeout(ctx, 250*time.Millisecond)
	defer cancel()
	profile, err := s.users.GetProfile(lookup, &userpb.GetProfileRequest{UserId: id})
	if err != nil {
		return ""
	}
	return push.Short(profile.GetProfile().GetName(), 80)
}

func pushFilename(s string) string {
	if strings.Contains(s, "://") {
		return ""
	}
	s = s[strings.LastIndexAny(s, "/\\")+1:]
	s = push.Short(s, 255)
	if s == "." || s == ".." || resourceIDPattern.MatchString(s) {
		return ""
	}
	return s
}

func previewBody(e *pb.Entry) string {
	c := e.GetContent()
	var body string
	switch e.GetKind() {
	case pb.Kind_KIND_TEXT:
		body = c.GetText().GetText()
	case pb.Kind_KIND_RICH_TEXT:
		var b strings.Builder
		for _, n := range c.GetRichText().GetNodes() {
			b.WriteString(n.GetText())
		}
		body = b.String()
	case pb.Kind_KIND_IMAGE:
		body = "[图片] " + c.GetMedia().GetCaption()
	case pb.Kind_KIND_VIDEO:
		body = "[视频] " + c.GetMedia().GetCaption()
	case pb.Kind_KIND_AUDIO:
		body = "[语音] " + c.GetMedia().GetCaption()
	case pb.Kind_KIND_FILE:
		body = "[文件] " + pushFilename(c.GetMedia().GetFilename())
	case pb.Kind_KIND_CONTACT_CARD:
		body = "[名片]"
	case pb.Kind_KIND_CALL:
		body = "[通话]"
	case pb.Kind_KIND_LINK:
		body = c.GetLink().GetTitle()
		if strings.TrimSpace(body) == "" {
			body = "[链接]"
		}
	case pb.Kind_KIND_ENCRYPTED:
		body = "[私密消息]"
	}
	if body = push.Short(body, 180); body == "" {
		return "[消息]"
	}
	return body
}
func (m *remoteMessage) preview(count int64) (string, string) {
	if m.entry.Kind == pb.Kind_KIND_ENCRYPTED {
		return "AirIM", "[私密消息]"
	}
	name, body := m.senderName, previewBody(m.entry)
	if m.group != "" {
		name = push.Short(m.groupName, 80)
		if name == "" {
			name = "群聊"
		}
		if m.senderName != "" {
			body = m.senderName + "：" + body
		}
	}
	if name == "" {
		name = "AirIM"
	}
	suffix := ""
	if count > 1 {
		suffix = fmt.Sprintf("（%d 条未读）", count)
	}
	return push.Short(name, 80-utf8.RuneCountInString(suffix)) + suffix, push.Short(body, 180)
}
