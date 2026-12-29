package message

import (
	"bytes"
	"context"
	"image/png"
	"net/url"
	"regexp"
	"strconv"
	"strings"
	"unicode/utf8"

	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	keypb "github.com/nyan233/airim/service/key/client/pb"
	mediapb "github.com/nyan233/airim/service/media/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

var clientIDPattern = regexp.MustCompile("^[A-Za-z0-9_.-]{1,100}$")
var resourceIDPattern = regexp.MustCompile("^a_[a-f0-9]{32}$")

func invalidContent(explanation string) error {
	return reject(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT, explanation)
}

func validText(value string, max int) bool { return len(value) <= max && utf8.ValidString(value) }

func checkedContent(req *pb.SendRequest) ([]byte, error) {
	return encodeContent(req, false)
}

func encodeContent(req *pb.SendRequest, block bool) ([]byte, error) {
	content := req.GetContent()
	if content == nil || !clientIDPattern.MatchString(req.GetClientMsgId()) {
		return nil, invalidContent("client_msg_id and structured content required")
	}
	if media := content.GetMedia(); media != nil {
		// File names are a server snapshot, never part of a client's retry key.
		media.Filename = ""
	}
	if content.GetBody() == nil || proto.Size(content) > 12<<10 {
		return nil, invalidContent("provide exactly one content variant within 12 KiB")
	}
	switch req.GetKind() {
	case pb.Kind_KIND_CONTACT_CARD:
		id := content.GetContactCard().GetContactId()
		if id <= 0 || req.GetGroupId() != "" || id == req.GetPeerId() {
			return nil, invalidContent("invalid private contact card")
		}
		// Only the target is part of the sender's intent. Ignore supplied display fields.
		content = cardContent(&pb.ContactCardContent{ContactId: id})
	case pb.Kind_KIND_TEXT:
		value := content.GetText().GetText()
		if !validText(value, 8192) || value == "" || (!block && strings.TrimSpace(value) == "") {
			return nil, invalidContent("invalid text content")
		}
	case pb.Kind_KIND_RICH_TEXT:
		nodes := content.GetRichText().GetNodes()
		if len(nodes) == 0 || len(nodes) > 128 {
			return nil, invalidContent("invalid rich text nodes")
		}
		hadText := false
		for _, node := range nodes {
			if node.GetText() == "" || !validText(node.GetText(), 8192) || node.GetMentionUserId() < 0 {
				return nil, invalidContent("invalid rich text node")
			}
			hadText = hadText || strings.TrimSpace(node.Text) != ""
		}
		if !hadText {
			return nil, invalidContent("rich text is empty")
		}
	case pb.Kind_KIND_IMAGE, pb.Kind_KIND_AUDIO, pb.Kind_KIND_VIDEO, pb.Kind_KIND_FILE:
		m := content.GetMedia()
		if !resourceIDPattern.MatchString(m.GetResourceId()) || !validText(m.GetCaption(), 2048) {
			return nil, invalidContent("invalid media content")
		}
	case pb.Kind_KIND_LINK:
		link := content.GetLink()
		address, err := url.Parse(link.GetUrl())
		if err != nil || !validText(link.GetUrl(), 2048) || address.Hostname() == "" ||
			(address.Scheme != "http" && address.Scheme != "https") || address.User != nil ||
			!validText(link.GetTitle(), 512) || !validText(link.GetDescription(), 2048) {
			return nil, invalidContent("invalid external link")
		}
		if logo := link.GetLogoPng(); len(logo) > 0 {
			config, err := png.DecodeConfig(bytes.NewReader(logo))
			if err != nil || len(logo) > 4096 || config.Width > 128 || config.Height > 128 {
				return nil, invalidContent("invalid link logo")
			}
		}
	case pb.Kind_KIND_ENCRYPTED:
		sealed := content.GetEncrypted()
		if !clientIDPattern.MatchString(sealed.GetProtocol()) || len(sealed.GetEnvelopes()) == 0 ||
			len(sealed.GetEnvelopes()) > 32 || len(sealed.GetResourceIds()) > 8 {
			return nil, invalidContent("invalid encrypted content")
		}
		devices := make(map[string]bool)
		for _, envelope := range sealed.Envelopes {
			id := envelope.GetDeviceId()
			if !mqtt.DeviceIDPattern.MatchString(id) || devices[id] || envelope.GetBundleVersion() <= 0 || len(envelope.GetCiphertext()) == 0 {
				return nil, invalidContent("invalid or duplicate encrypted recipient")
			}
			devices[id] = true
		}
		assets := make(map[string]bool)
		for _, id := range sealed.ResourceIds {
			if !resourceIDPattern.MatchString(id) || assets[id] {
				return nil, invalidContent("invalid or duplicate encrypted attachment")
			}
			assets[id] = true
		}
	default:
		return nil, invalidContent("unsupported message kind")
	}
	return proto.MarshalOptions{Deterministic: true}.Marshal(content)
}

func attachmentIDs(content *pb.MessageContent) []string {
	if media := content.GetMedia(); media != nil {
		return []string{media.ResourceId}
	}
	return content.GetEncrypted().GetResourceIds()
}

func contentForDevice(content *pb.MessageContent, device string) *pb.MessageContent {
	sealed := content.GetEncrypted()
	if sealed == nil {
		return content
	}
	for _, envelope := range sealed.Envelopes {
		if envelope.DeviceId == device {
			return &pb.MessageContent{Body: &pb.MessageContent_Encrypted{
				Encrypted: &pb.EncryptedContent{Protocol: sealed.Protocol, Envelopes: []*pb.DeviceEnvelope{envelope}, ResourceIds: sealed.ResourceIds},
			}}
		}
	}
	return nil
}

func (s *Server) validateDeliveryContent(ctx context.Context, t conversationTarget, req *pb.SendRequest) error {
	content := req.GetContent()
	if sealed := content.GetEncrypted(); sealed != nil {
		if t.group != "" {
			return invalidContent("encrypted content is available in private conversations")
		}
		if err := deviceRequired(t.device); err != nil {
			return err
		}
		targets := &keypb.CheckRecipientsRequest{SenderId: t.owner, PeerId: t.peer}
		for _, envelope := range sealed.Envelopes {
			targets.Recipients = append(targets.Recipients, &keypb.Recipient{DeviceId: envelope.DeviceId, BundleVersion: envelope.BundleVersion})
		}
		if _, err := s.keys.CheckRecipients(ctx, targets); err != nil {
			return err
		}
	}
	if rich := content.GetRichText(); rich != nil {
		ids, err := mentionIDs(t, rich)
		if err != nil {
			return err
		}
		if len(ids) > 0 {
			group, err := s.groups.ResolveMentions(ctx, &grouppb.MentionRequest{GroupId: t.group, SenderId: t.owner, UserIds: ids})
			if err != nil {
				return err
			}
			if err := bindMentions(rich, group); err != nil {
				return err
			}
		}
	}
	prefixes := map[pb.Kind]string{pb.Kind_KIND_IMAGE: "image/", pb.Kind_KIND_AUDIO: "audio/", pb.Kind_KIND_VIDEO: "video/"}
	for _, id := range attachmentIDs(content) {
		res, err := s.media.CheckAttachment(ctx, &mediapb.CheckAttachmentRequest{ResourceId: id, UserId: t.owner})
		if err != nil {
			return err
		}
		asset := res.GetAsset()
		if req.Kind == pb.Kind_KIND_FILE && content.GetMedia() != nil {
			content.GetMedia().Filename = pushFilename(asset.GetFilename())
		}
		if (asset.GetMode() == mediapb.Mode_MODE_CLIENT_ENCRYPTED) != (content.GetEncrypted() != nil) {
			return invalidContent("attachment encryption mode must match the message")
		}
		if prefix := prefixes[req.Kind]; prefix != "" && !strings.HasPrefix(asset.GetMediaType(), prefix) {
			return invalidContent("media MIME type must match the message kind")
		}
	}
	return nil
}

func mentionIDs(t conversationTarget, rich *pb.RichTextContent) ([]int64, error) {
	var ids []int64
	seen := map[int64]bool{}
	for _, node := range rich.Nodes {
		id := node.GetMentionUserId()
		if id == 0 || seen[id] {
			continue
		}
		if t.group == "" && (id == t.owner || id == t.peer) {
			continue
		}
		if t.group == "" || id == t.owner || len(ids) >= 16 {
			return nil, invalidContent("invalid mention target or count")
		}
		seen[id] = true
		ids = append(ids, id)
	}
	return ids, nil
}

func bindMentions(rich *pb.RichTextContent, group *grouppb.MembersResponse) error {
	members := map[int64]*grouppb.Member{}
	for _, m := range group.Members {
		members[m.UserId] = m
	}
	for _, node := range rich.Nodes {
		if node.MentionUserId == 0 {
			continue
		}
		m := members[node.MentionUserId]
		if m == nil {
			return invalidContent("unknown group member")
		}
		if !m.IsBot {
			name := m.Card
			if name == "" {
				name = strconv.FormatInt(m.UserId, 10)
			}
			node.Text = "@" + name
		}
	}
	rich.MentionRevision = group.Revision
	return nil
}
