package message

import (
	"bytes"
	"errors"
	"image"
	"image/png"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/message/client/pb"
	jjs "github.com/nyan233/jjs-go"
	"google.golang.org/protobuf/proto"
)

func TestCallHistoryWireFormatAndSenderBoundary(t *testing.T) {
	summary := &pb.MessageContent{Body: &pb.MessageContent_Call{Call: &pb.CallContent{CallId: "0123456789abcdef0123456789abcdef", Video: true, Result: "COMPLETED", DurationMs: 45600}}}
	data, err := jjs.Marshal(&pb.Entry{Kind: pb.Kind_KIND_CALL, Content: summary})
	if err != nil {
		t.Fatal(err)
	}
	var record pb.Entry
	if err = jjs.Unmarshal(data, &record); err != nil || !proto.Equal(summary, record.Content) {
		t.Fatal("lost call summary in gateway JSON", err)
	}
	if _, err = checkedContent(&pb.SendRequest{ClientMsgId: "fake", Kind: pb.Kind_KIND_CALL, Content: summary}); err == nil {
		t.Fatal("client forged call history")
	}
	if _, err = checkedContent(&pb.SendRequest{ClientMsgId: "call:" + summary.GetCall().CallId, Kind: pb.Kind_KIND_TEXT, Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: "fake"}}}}); err == nil {
		t.Fatal("reserved call ID accepted")
	}
	if _, err = (&Server{}).RecordCall(t.Context(), &pb.RecordCallRequest{CallerId: 1, CalleeId: 2, Call: summary.GetCall()}); err == nil {
		t.Fatal("public call history submission succeeded")
	}
}

func TestStructuredContentGatewayContract(t *testing.T) {
	for _, input := range []string{
		`{"client_msg_id":"card","kind":9,"content":{"contact_card":{"contact_id":9}}}`,
		`{"client_msg_id":"text","kind":1,"content":{"text":{"text":"你好"}}}`,
		`{"client_msg_id":"rich","kind":2,"content":{"rich_text":{"nodes":[{"text":"Bob","mention_user_id":7}]}}}`,
		`{"client_msg_id":"video","kind":5,"content":{"media":{"resource_id":"a_00000000000000000000000000000001"}}}`,
		`{"client_msg_id":"link","kind":7,"content":{"link":{"url":"https://example.com/share"}}}`,
	} {
		var req pb.SendRequest
		if err := jjs.Unmarshal([]byte(input), &req); err != nil {
			t.Fatal(err)
		}
		body, err := checkedContent(&req)
		if err != nil {
			t.Fatal(err)
		}
		var stored pb.MessageContent
		if err := proto.Unmarshal(body, &stored); err != nil {
			t.Fatal(err)
		}
		output, err := jjs.Marshal(&pb.Entry{Kind: req.Kind, Content: &stored})
		if err != nil {
			t.Fatal(err)
		}
		var entry pb.Entry
		if err := jjs.Unmarshal(output, &entry); err != nil {
			t.Fatal(err)
		}
		if !proto.Equal(entry.Content, req.Content) {
			t.Fatalf("content changed across gateway and storage: %s", output)
		}
	}
}

func TestContentDisallowsAmbiguousJSONAndMismatchedKind(t *testing.T) {
	var content pb.MessageContent
	if err := jjs.Unmarshal([]byte(`{"text":{"text":"hello"},"link":{"url":"https://example.com"}}`), &content); err == nil {
		t.Fatal("two variants were accepted in the gateway JSON")
	}
	req := &pb.SendRequest{ClientMsgId: "id", Kind: pb.Kind_KIND_TEXT, Content: &pb.MessageContent{
		Body: &pb.MessageContent_Link{Link: &pb.LinkContent{Url: "https://example.com"}},
	}}
	_, err := checkedContent(req)
	var status *rpc.RemoteError
	if !errors.As(err, &status) || status.Code != int32(pb.ErrorCode_MESSAGE_INVALID_ARGUMENT) {
		t.Fatalf("mismatched kind response = %v", err)
	}
}

func TestEncryptedContentProjectsOneDeviceEnvelope(t *testing.T) {
	first := &pb.DeviceEnvelope{DeviceId: "phone", BundleVersion: 1, Ciphertext: []byte("a")}
	second := &pb.DeviceEnvelope{DeviceId: "desktop", BundleVersion: 1, Ciphertext: []byte("b")}
	content := &pb.MessageContent{Body: &pb.MessageContent_Encrypted{
		Encrypted: &pb.EncryptedContent{Protocol: "protocol", Envelopes: []*pb.DeviceEnvelope{first, second}},
	}}
	view := contentForDevice(content, "desktop").GetEncrypted()
	if len(view.Envelopes) != 1 || !proto.Equal(view.Envelopes[0], second) {
		t.Fatal("device received another device's envelope")
	}
	if contentForDevice(content, "new-device") != nil || len(content.GetEncrypted().Envelopes) != 2 {
		t.Fatal("new device received content or projection mutated storage input")
	}
}

func TestLinkLogoValidation(t *testing.T) {
	var valid bytes.Buffer
	if err := png.Encode(&valid, image.NewNRGBA(image.Rect(0, 0, 32, 32))); err != nil {
		t.Fatal(err)
	}
	for _, tt := range []struct {
		name string
		logo []byte
		ok   bool
	}{
		{"valid", valid.Bytes(), true}, {"invalid", []byte("not an image"), false}, {"oversized", make([]byte, 4097), false},
	} {
		t.Run(tt.name, func(t *testing.T) {
			req := &pb.SendRequest{ClientMsgId: "logo", Kind: pb.Kind_KIND_LINK, Content: &pb.MessageContent{Body: &pb.MessageContent_Link{Link: &pb.LinkContent{Url: "https://example.com", LogoPng: tt.logo}}}}
			_, err := checkedContent(req)
			if (err == nil) != tt.ok {
				t.Fatalf("logo validity: %v", err)
			}
		})
	}
}
