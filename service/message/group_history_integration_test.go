//go:build integration

package message

import (
	"fmt"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	"google.golang.org/protobuf/proto"
	"testing"
)

func TestGroupWindowPaging(t *testing.T) {
	ctx := t.Context()
	dbtest.Isolate(t)
	store, err := openStore(ctx, false)
	if err != nil {
		t.Fatal(err)
	}
	defer store.Close()
	s := Server{db: store}
	if _, err = store.Insert(ctx, &model.GroupStream{Id: 1, GroupId: "room", LatestMsgId: 120}); err != nil {
		t.Fatal(err)
	}
	data, _ := proto.Marshal(&pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: "hello"}}})
	for id := int64(1); id <= 120; id++ {
		k := key(-1, id)
		if _, err = store.Insert(ctx, &model.Meta{Key: k, ConversationId: -1, MsgId: id, SenderId: 2, ClientMsgId: fmt.Sprint(id), Kind: int64(pb.Kind_KIND_TEXT)}); err != nil {
			t.Fatal(err)
		}
		if _, err = store.Insert(ctx, &model.Payload{Key: k, Data: data}); err != nil {
			t.Fatal(err)
		}
	}
	target := conversationTarget{owner: 1, group: "room", firstVisible: 21, joinedAfter: 120}
	for _, tc := range []struct {
		history            bool
		bound, first, last int64
		more               bool
	}{{true, 0, 120, 71, true}, {true, 71, 70, 21, false}, {true, 21, 0, 0, false}, {false, 0, 21, 70, true}, {false, 70, 71, 120, false}} {
		page, err := s.page(ctx, target, &tc.bound, 50, tc.history)
		if err != nil {
			t.Fatal(err)
		}
		if tc.first == 0 {
			if len(page.Messages) != 0 || page.HasMore {
				t.Fatal("leaked history")
			}
			continue
		}
		if len(page.Messages) != 50 || page.Messages[0].MsgId != tc.first || page.Messages[49].MsgId != tc.last || page.HasMore != tc.more {
			t.Fatalf("unexpected page %v, %d, %v", tc, len(page.Messages), page.HasMore)
		}
	}
	target.firstVisible = 121
	page, err := s.page(ctx, target, proto.Int64(0), 50, false)
	if err != nil || len(page.Messages) != 0 || page.Cursor != 120 {
		t.Fatal(page, err)
	}
}
