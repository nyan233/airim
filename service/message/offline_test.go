package message

import (
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	push "github.com/nyan233/airim/service/syspush/client"
	"strings"
	"testing"
	"time"
)

func TestPreviewAndEnvelopeProjection(t *testing.T) {
	media := &pb.MediaContent{Caption: "  集合\n 地点 ", Filename: "C:\\docs\\合同.pdf"}
	m := &remoteMessage{entry: &pb.Entry{Content: &pb.MessageContent{Body: &pb.MessageContent_Media{Media: media}}}, senderName: "林夏", group: "example", groupName: "周末骑行"}
	for kind, want := range map[pb.Kind]string{pb.Kind_KIND_IMAGE: "[图片] 集合 地点", pb.Kind_KIND_VIDEO: "[视频] 集合 地点", pb.Kind_KIND_AUDIO: "[语音] 集合 地点", pb.Kind_KIND_FILE: "[文件] 合同.pdf"} {
		m.entry.Kind = kind
		title, body := m.preview(3)
		if title != "周末骑行（3 条未读）" || body != "林夏："+want {
			t.Fatal(title, body)
		}
	}
	m.groupName = strings.Repeat("群", 100)
	if title, _ := m.preview(12); len([]rune(title)) > 80 || !strings.HasSuffix(title, "（12 条未读）") {
		t.Fatal(title)
	}
	m.entry = &pb.Entry{Kind: pb.Kind_KIND_ENCRYPTED, SentAtMs: time.Now().UnixMilli(), SenderId: 1, Content: &pb.MessageContent{Body: &pb.MessageContent_Encrypted{Encrypted: &pb.EncryptedContent{Envelopes: []*pb.DeviceEnvelope{{DeviceId: "phone", Ciphertext: []byte{1}}}}}}}
	if title, body := m.preview(99); title != "AirIM" || body != "[私密消息]" {
		t.Fatal("private preview leak")
	}
	var b offlineBatch
	b.add(m, 1, "phone")
	b.add(m, 2, "tablet")
	b.add(m, 2, "phone")
	if len(b.devices) != 1 || b.devices[0].candidate.DeviceId != "phone" {
		t.Fatal("device projection")
	}
	conflict := &mqpb.PublishResponse{Status: &mqpb.Status{Source: "mq", Code: int32(mqpb.ErrorCode_MQ_VERSION_CONFLICT)}}
	if confirmedPreview(conflict) {
		t.Fatal("uncommitted publication acknowledged")
	}
	conflict.Location = &mqpb.Location{Topic: push.Topic}
	conflict.Duplicate = true
	if !confirmedPreview(conflict) {
		t.Fatal("first committed preview was lost")
	}
}
