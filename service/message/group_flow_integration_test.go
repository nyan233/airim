//go:build integration

package message

import (
	"context"
	"crypto/rand"
	"fmt"
	"testing"

	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	groups "github.com/nyan233/airim/service/group"
	gp "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	lr "github.com/nyan233/littlerpc/core/common/context"
	"google.golang.org/protobuf/proto"
)

// Serve the reciprocal Group and Message calls on loopback. The caller
// contexts below represent two services that normally run in separate processes.
type groupFlow struct {
	group   *groups.Server
	message *Server
}

func (f *groupFlow) CheckAccess(ctx *lr.Context, r *gp.AccessRequest) (*gp.AccessResponse, error) {
	return f.group.CheckAccess(ctx, r)
}
func (f *groupFlow) ResolveMentions(ctx *lr.Context, r *gp.MentionRequest) (*gp.MembersResponse, error) {
	return f.group.ResolveMentions(ctx, r)
}
func (f *groupFlow) GetGroupJoinBoundary(ctx *lr.Context, r *pb.GroupBoundaryRequest) (*pb.BoundaryResponse, error) {
	return f.message.GetGroupJoinBoundary(ctx, r)
}

func TestGroupAdmissionAndMentionFlow(t *testing.T) {
	dbtest.Isolate(t)
	t.Setenv("AIRIM_RPC_IDENTITY_KEY", rand.Text()+rand.Text())
	checks := new(privateChecks)
	checks.serve(t, "user", "AIRIM_USER_ADDR")
	checks.serve(t, "bot", "AIRIM_BOT_ADDR")
	f := new(groupFlow)
	serveFixture(t, "message", "AIRIM_MESSAGE_ADDR", f)
	serveFixture(t, "group", "AIRIM_GROUP_ADDR", f)
	var err error
	f.group, err = groups.NewFromEnv(t.Context())
	if err != nil {
		t.Fatal(err)
	}
	defer f.group.Close()
	f.message, err = NewFromEnv(t.Context())
	if err != nil {
		t.Fatal(err)
	}
	defer f.message.Close()
	f.message.direct.bus = new(recordingBus)
	actor := func(service string, uid int64) context.Context {
		ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: service})
		return rpc.WithIdentity(ctx, rpc.Identity{Type: "user", Key: fmt.Sprint(uid), DeviceID: "device"})
	}
	groupOwner, sender, reader := actor("group", 1), actor("message", 1), actor("message", 3)
	created, err := f.group.Create(groupOwner, &gp.CreateRequest{Name: "room", RequestId: "create-room", NewMemberHistoryLimit: proto.Uint32(1)})
	if err != nil {
		t.Fatal(err)
	}
	id := created.Group.GroupId
	for _, key := range []string{"hidden", "visible"} {
		_, err = f.message.Send(sender, &pb.SendRequest{GroupId: id, ClientMsgId: key, Kind: pb.Kind_KIND_TEXT, Content: &pb.MessageContent{Body: &pb.MessageContent_Text{Text: &pb.TextContent{Text: key}}}})
		if err != nil {
			t.Fatal(err)
		}
	}
	join := &gp.MemberRequest{GroupId: id, RequestId: "invite-user", UserId: 3, ExpectedHistoryLimit: proto.Uint32(1)}
	if _, err = f.group.AddMember(groupOwner, join); err != nil {
		t.Fatal(err)
	}
	if _, err = f.group.SetMyCard(actor("group", 3), &gp.CardRequest{GroupId: id, Card: "林夏", RequestId: "card-001"}); err != nil {
		t.Fatal(err)
	}
	send := &pb.SendRequest{GroupId: id, Kind: pb.Kind_KIND_RICH_TEXT, ClientMsgId: "mention", Content: &pb.MessageContent{Body: &pb.MessageContent_RichText{RichText: &pb.RichTextContent{MentionRevision: 999, Nodes: []*pb.RichTextNode{{Text: "@fake", MentionUserId: 3}}}}}}
	for range 2 {
		sent, err := f.message.Send(sender, send)
		if err != nil {
			t.Fatal(err)
		}
		rich := sent.Message.Content.GetRichText()
		if sent.Message.MsgId != 3 || rich.MentionRevision != 3 || rich.Nodes[0].Text != "@林夏" {
			t.Fatal(sent)
		}
	}
	if _, err = f.group.AddMember(groupOwner, join); err != nil {
		t.Fatal(err)
	}
	page, err := f.message.Sync(reader, &pb.SyncRequest{GroupId: id, After: proto.Int64(0)})
	if err != nil || len(page.Messages) != 2 || page.Messages[0].MsgId != 2 || page.Messages[1].Content.GetRichText().MentionRevision != 3 {
		t.Fatal(page, err)
	}
	if _, err = f.message.CheckStatus(reader, &pb.CheckStatusRequest{GroupId: id, MsgIds: []int64{1}}); err == nil {
		t.Fatal("hidden status exposed")
	}
	if _, err = f.message.Revoke(sender, &pb.MessageRequest{GroupId: id, MsgId: 1}); err != nil {
		t.Fatal(err)
	}
	filtered, err := f.message.CheckStatus(reader, &pb.CheckStatusRequest{GroupId: id, AfterRevocationSeq: proto.Int64(0)})
	if err != nil || len(filtered.Messages) != 0 || filtered.GetScannedThrough() != 1 {
		t.Fatalf("invisible revocation: %v %v", filtered, err)
	}
	if _, err = f.message.Revoke(sender, &pb.MessageRequest{GroupId: id, MsgId: 2}); err != nil {
		t.Fatal(err)
	}
	mixed, err := f.message.CheckStatus(reader, &pb.CheckStatusRequest{GroupId: id, AfterRevocationSeq: proto.Int64(0)})
	if err != nil || len(mixed.Messages) != 1 || mixed.Messages[0].MsgId != 2 || mixed.GetScannedThrough() != 2 {
		t.Fatal(mixed, err)
	}
	if _, err = f.group.RemoveMember(groupOwner, &gp.MemberRequest{GroupId: id, UserId: 3, RequestId: "remove-user"}); err != nil {
		t.Fatal(err)
	}
	if _, err = f.message.History(reader, &pb.HistoryRequest{GroupId: id}); err == nil {
		t.Fatal("removed member retained access")
	}
}
