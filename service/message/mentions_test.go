package message

import (
	gp "github.com/nyan233/airim/service/group/client/pb"
	"github.com/nyan233/airim/service/message/client/pb"
	"testing"
)

func TestGroupMentionIdentity(t *testing.T) {
	target := conversationTarget{group: "room", owner: 1}
	rich := &pb.RichTextContent{Nodes: []*pb.RichTextNode{{Text: "@林夏"}, {Text: "@fake", MentionUserId: 2}, {Text: "@fake2", MentionUserId: 2}}}
	ids, err := mentionIDs(target, rich)
	if err != nil || len(ids) != 1 || ids[0] != 2 {
		t.Fatal(ids, err)
	}
	if err := bindMentions(rich, &gp.MembersResponse{Revision: 9, Members: []*gp.Member{{UserId: 2, Card: "陈晨"}}}); err != nil {
		t.Fatal(err)
	}
	if rich.Nodes[0].Text != "@林夏" || rich.Nodes[1].Text != "@陈晨" || rich.Nodes[2].Text != "@陈晨" || rich.MentionRevision != 9 {
		t.Fatal(rich)
	}
	for id := int64(3); id <= 17; id++ {
		rich.Nodes = append(rich.Nodes, &pb.RichTextNode{MentionUserId: id})
	}
	if _, err := mentionIDs(target, rich); err != nil {
		t.Fatal(err)
	}
	rich.Nodes = append(rich.Nodes, &pb.RichTextNode{MentionUserId: 18})
	if _, err := mentionIDs(target, rich); err == nil {
		t.Fatal("17 targets accepted")
	}
}
