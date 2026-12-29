//go:build integration

package message

import (
	"crypto/rand"
	"fmt"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/message/client/model"
	"github.com/nyan233/airim/service/message/client/pb"
	lrpcctx "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/proto"
)

func (*privateChecks) CheckAccess(_ *lrpcctx.Context, req *grouppb.AccessRequest) (*grouppb.AccessResponse, error) {
	return &grouppb.AccessResponse{Status: &grouppb.Status{}, CanRead: req.GroupId == "room" && req.UserId == 1}, nil
}

func TestRevocationLog(t *testing.T) {
	dbtest.Isolate(t)
	t.Setenv("AIRIM_RPC_IDENTITY_KEY", rand.Text()+rand.Text())
	t.Setenv("AIRIM_BOT_EVENTS", "off")
	new(privateChecks).serve(t, "group", "AIRIM_GROUP_ADDR")
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1", DeviceID: "phone"})
	s, err := NewFromEnv(ctx)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	s.direct.bus = new(concurrentBus)
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		if err := tx.InsertBatch(ctx, model.Conversation{Id: 7, LowId: 1, HighId: 2, LatestMsgId: 101},
			model.GroupStream{Id: 7, GroupId: "room", LatestMsgId: 1}); err != nil {
			return err
		}
		for id, last := range map[int64]int64{7: 101, -7: 1} {
			for n := int64(1); n <= last; n++ {
				row := model.Meta{Key: key(id, n), ConversationId: id, MsgId: n, SenderId: 1,
					ClientMsgId: fmt.Sprint(n), Kind: int64(pb.Kind_KIND_TEXT), SentAtMs: time.Now().UnixMilli()}
				if err := tx.InsertBatch(ctx, row, model.Payload{Key: row.Key, Data: []byte{1}}); err != nil {
					return err
				}
			}
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	checkHead := func(want int64) {
		t.Helper()
		list, err := s.ListConversations(ctx, &pb.ListRequest{})
		if err != nil || len(list.Conversations) != 1 || list.Conversations[0].LatestRevocationSeq == nil ||
			list.Conversations[0].GetLatestRevocationSeq() != want || list.Conversations[0].LatestMsgId != 101 {
			t.Fatalf("want head %d, got %v, %v", want, list, err)
		}
	}
	checkHead(0)
	// A failed log write must leave both the head and the message intact.
	collision := model.Revocation{Key: key(7, 100), ConversationId: 7, MsgId: 100, Seq: 1, RevokedAtMs: 1}
	if _, err := s.db.Insert(ctx, collision); err != nil {
		t.Fatal(err)
	}
	if _, err := s.Revoke(ctx, &pb.MessageRequest{PeerId: 2, MsgId: 100}); err == nil {
		t.Fatal("revoke succeeded despite failed log write")
	}
	checkHead(0)
	status, err := s.CheckStatus(ctx, &pb.CheckStatusRequest{PeerId: 2, MsgIds: []int64{100}})
	if err != nil || len(status.Messages) != 1 || status.Messages[0].RevokedAtMs != 0 {
		t.Fatalf("revocation leaked after rollback: %v %v", status, err)
	}
	if _, err := s.db.Delete(ctx, collision, eq("record_key", collision.Key)); err != nil {
		t.Fatal(err)
	}
	// Simultaneous first revokes must allocate distinct positions. A replay
	// of the same message must not consume another position.
	results := make(chan error, 3)
	for _, id := range []int64{101, 100, 101} {
		go func() {
			_, err := s.Revoke(ctx, &pb.MessageRequest{PeerId: 2, MsgId: id})
			results <- err
		}()
	}
	for range 3 {
		if err := <-results; err != nil {
			t.Error(err)
		}
	}
	checkHead(2)
	for n := int64(99); n > 0; n-- {
		if _, err := s.Revoke(ctx, &pb.MessageRequest{PeerId: 2, MsgId: n}); err != nil {
			t.Fatal(err)
		}
	}
	checkHead(101)
	recipient := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "2", RBACKey: "im:2", DeviceID: "other"})
	seen := map[int64]bool{}
	var seq int64
	for _, count := range []int{100, 1, 0} {
		page, err := s.CheckStatus(recipient, &pb.CheckStatusRequest{PeerId: 1, AfterRevocationSeq: &seq})
		if err != nil || len(page.Messages) != count {
			t.Fatalf("after %d: %v %v", seq, page, err)
		}
		for _, item := range page.Messages {
			seq++
			if item.RevocationSeq != seq || seen[item.MsgId] || item.RevokedAtMs == 0 {
				t.Fatalf("bad change at %d: %v", seq, item)
			}
			seen[item.MsgId] = true
		}
	}
	if _, err := s.Revoke(ctx, &pb.MessageRequest{GroupId: "room", MsgId: 1}); err != nil {
		t.Fatal(err)
	}
	groups, err := s.ListGroupConversations(ctx, &pb.ListGroupConversationsRequest{})
	if err != nil || len(groups.Conversations) != 2 || groups.Conversations[1].GetLatestRevocationSeq() != 1 {
		t.Fatalf("groups: %v, %v", groups, err)
	}
	group := &pb.CheckStatusRequest{GroupId: "room", AfterRevocationSeq: proto.Int64(0)}
	if page, err := s.CheckStatus(ctx, group); err != nil || len(page.Messages) != 1 || page.Messages[0].MsgId != 1 {
		t.Fatalf("group page: %v, %v", page, err)
	}
	if _, err := s.CheckStatus(recipient, group); err == nil {
		t.Fatal("read after losing group membership")
	}
	for _, invalid := range []*pb.CheckStatusRequest{
		{PeerId: 2, AfterRevocationSeq: proto.Int64(-1)},
		{PeerId: 2, AfterRevocationSeq: proto.Int64(0), MsgIds: []int64{1}},
	} {
		if _, err := s.CheckStatus(ctx, invalid); err == nil {
			t.Fatalf("accepted %v", invalid)
		}
	}
}
