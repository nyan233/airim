package client

import (
	"github.com/nyan233/airim/service/syspush/client/pb"
	"google.golang.org/protobuf/proto"
	"strings"
	"testing"
)

func TestSanitizeAndScope(t *testing.T) {
	if Short(" a\n\t b\u202ec", 16) != "a b c" || Short("小林👩‍💻你好", 5) != "小林…" {
		t.Fatal("unsafe preview truncation")
	}
	ref := ConversationRef(12, "phone", 32, "")
	if ref == ConversationRef(12, "phone", 0, "32") || ref == ConversationRef(11, "phone", 32, "") || ref == ConversationRef(12, "desktop", 32, "") {
		t.Fatal("overlapping conversations")
	}
	p := &pb.Push{BindingRef: strings.Repeat("b", 32), Title: "群", Body: "[文件]", ConversationRef: ref}
	a, err := NewEvent(Chat, "1", 5000, p)
	if err != nil {
		t.Fatal(err)
	}
	b, err := NewEvent(Chat, "2", 6000, p)
	if err != nil || b.EventId == a.EventId || b.PartitionKey != a.PartitionKey {
		t.Fatal("event ordering key")
	}
	if err = proto.Unmarshal(a.Payload, p); err != nil || p.ExpiresAtMs != 125000 {
		t.Fatal("absolute expiry")
	}
	if _, err = NewEvent(Friend, "1", 5000, p); err == nil {
		t.Fatal("friend text override")
	}
	if _, err = NewEvent("timeline.liked", "1", 5000, p); err == nil {
		t.Fatal("unexpected template")
	}
}
