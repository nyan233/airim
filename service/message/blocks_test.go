package message

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
)

func TestStreamPolicy(t *testing.T) {
	start := time.Date(2026, 12, 15, 10, 0, 0, 0, time.UTC).UnixMilli()
	end := start + 86400000
	if expired(start, end-1) || !expired(start, end) || !expired(start, end+1) {
		t.Fatal("24h write boundary must be exclusive")
	}
	for _, caller := range []string{"", "gateway", "admin", "message", "bot"} {
		ctx := rpc.WithHeaders(context.Background(), rpc.Headers{FromService: caller})
		if (botOnly(ctx) == nil) != (caller == "bot") {
			t.Fatalf("unexpected stream writer %q", caller)
		}
	}
	row := &model.Meta{SenderId: 5, InstallationId: "i"}
	if checkWriter(row, &pb.StreamRef{BotUserId: 5, InstallationId: "i"}) != nil {
		t.Fatal("stream owner rejected")
	}
	for _, ref := range []*pb.StreamRef{nil, {BotUserId: 5}, {BotUserId: 6, InstallationId: "i"}, {BotUserId: 5, InstallationId: "old"}} {
		var remote *rpc.RemoteError
		if !errors.As(checkWriter(row, ref), &remote) || remote.Code != int32(pb.ErrorCode_MESSAGE_FORBIDDEN) {
			t.Fatal("wrong installation may append")
		}
	}
}
func TestMessageBlockUsesOriginalContent(t *testing.T) {
	input := &pb.SendRequest{ClientMsgId: "client-1", Kind: pb.Kind_KIND_TEXT, Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: "\n"}}}}
	raw, err := encodeContent(input, true)
	if err != nil {
		t.Fatal(err)
	}
	restored := &pb.MessageContent{}
	if proto.Unmarshal(raw, restored) != nil || !proto.Equal(restored, input.Content) {
		t.Fatal("lost explicit line break")
	}
	if _, err = checkedContent(input); err == nil {
		t.Fatal("ordinary message suddenly allows empty text")
	}
	for _, k := range []pb.Kind{pb.Kind_KIND_UNSPECIFIED, pb.Kind_KIND_MULTI_BLOCK, pb.Kind_KIND_CONTACT_CARD, pb.Kind_KIND_ENCRYPTED} {
		if botContent(k) {
			t.Fatalf("invalid block kind %v", k)
		}
	}
	for _, name := range []string{"normal", "reason", "finished_normally", "is_finished"} {
		if (&pb.Block{}).ProtoReflect().Descriptor().Fields().ByJSONName(name) != nil {
			t.Fatalf("leaked completion metadata %s", name)
		}
	}
}
