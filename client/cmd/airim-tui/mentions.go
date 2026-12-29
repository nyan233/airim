package main

import (
	"context"
	"fmt"
	"strings"

	group "github.com/nyan233/airim/client/pb/group"
	msg "github.com/nyan233/airim/client/pb/message"
)

// A line containing @ or @?prefix starts selection. Only explicit tokens
// from that account and group's last result carry an identity.
type mentionChoices struct {
	owner int64
	group string
	names map[string]*group.Member
}

func (t *terminal) findMentions(ctx context.Context, q string) error {
	v, err := t.runtime.Invoke(ctx, &group.SearchMembersRequest{GroupId: t.chat.group, Query: strings.TrimSpace(q), Limit: 20}, "group/SearchMembers")
	if err != nil {
		return err
	}
	choice := mentionChoices{owner: t.owner, group: t.chat.group, names: map[string]*group.Member{}}
	for _, m := range v.(*group.MembersResponse).Members {
		if m.UserId == t.owner || m.IsBot {
			continue
		}
		token := fmt.Sprintf("@{%d}", m.UserId)
		choice.names[token] = m
		t.out(token + "  " + visible(m.Card))
	}
	t.choices = choice
	if len(choice.names) == 0 {
		t.out("No matching members.")
	}
	return nil
}

func (t *terminal) bindMentions(r *msg.SendRequest, line string) {
	c := t.choices
	if r.GroupId == "" || c.group != r.GroupId || c.owner != t.owner || len(c.names) == 0 {
		return
	}
	var nodes []*msg.RichTextNode
	start := 0
	for i := 0; i < len(line); {
		offset := strings.Index(line[i:], "@{")
		if offset < 0 {
			break
		}
		i += offset
		end := strings.IndexByte(line[i:], '}')
		if end < 0 {
			break
		}
		end += i + 1
		if m := c.names[line[i:end]]; m != nil {
			if start < i {
				nodes = append(nodes, &msg.RichTextNode{Text: line[start:i]})
			}
			nodes = append(nodes, &msg.RichTextNode{Text: "@" + m.Card, MentionUserId: m.UserId})
			start = end
		}
		i = end
	}
	if len(nodes) == 0 {
		return
	}
	if start < len(line) {
		nodes = append(nodes, &msg.RichTextNode{Text: line[start:]})
	}
	r.Kind = msg.Kind_KIND_RICH_TEXT
	r.Content = &msg.MessageContent{Body: &msg.MessageContent_RichText{RichText: &msg.RichTextContent{Nodes: nodes}}}
}
