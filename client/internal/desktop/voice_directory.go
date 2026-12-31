package desktop

import (
	"context"

	"github.com/nyan233/airim/client/pb"
	call "github.com/nyan233/airim/client/pb/call"
	contact "github.com/nyan233/airim/client/pb/contact"
	group "github.com/nyan233/airim/client/pb/group"
	"google.golang.org/protobuf/proto"
)

// Protected by calls.mu. Only URLs returned by LookupMembers may be fetched.
type voiceDirectory struct {
	members, friends map[int64]string
	canRemind        bool
}

func (v *voiceDirectory) update(r *call.GroupVoiceResponse) {
	members := make(map[int64]string, len(r.GetRoom().GetMembers()))
	for _, m := range r.GetRoom().GetMembers() {
		members[m.UserId] = v.members[m.UserId]
		delete(v.friends, m.UserId)
	}
	v.members, v.canRemind = members, r.CanRemind
	if !r.CanRemind {
		v.friends = nil
	}
}

func (v *voiceDirectory) avatar(id int64) string {
	if u, ok := v.members[id]; ok {
		return u
	}
	return v.friends[id]
}

func (c *calls) voiceDetails(ctx context.Context, p *connection, q *pb.InvokeRequest) (proto.Message, error) {
	c.mu.Lock()
	req, err := c.voiceRequest(p, q)
	if err != nil {
		c.mu.Unlock()
		return nil, err
	}
	seat := c.voice
	v := &c.voicePeople
	if q.Route == "local/GroupVoiceAvatar" {
		url := v.avatar(req.TargetId)
		c.mu.Unlock()
		if url == "" {
			return nil, errScope
		}
		data, err := c.d.client.Runtime().VoiceAvatar(ctx, url)
		if err != nil {
			return nil, err
		}
		c.mu.Lock()
		valid := c.voice == seat && v.avatar(req.TargetId) == url
		c.mu.Unlock()
		if !valid {
			return nil, errScope
		}
		return voiceResponse(&pb.RuntimeAvatarResponse{Data: data})
	}

	friends := q.Route == "local/GroupVoiceFriends"
	ids := make([]int64, 0, len(v.members))
	if friends {
		if !v.canRemind {
			c.mu.Unlock()
			return nil, errScope
		}
		state := c.d.store.published.Load()
		for _, f := range state.Contacts {
			if _, present := v.members[f.PeerId]; !present && f.PeerId != state.OwnerId && f.State == contact.State_STATE_ACCEPTED {
				ids = append(ids, f.PeerId)
			}
		}
	} else {
		for id := range v.members {
			ids = append(ids, id)
		}
	}
	c.mu.Unlock()

	// Keep heartbeats and leave responsive during directory and image requests.
	out := new(group.MembersResponse)
	for len(ids) > 0 {
		n := min(100, len(ids))
		batch := ids[:n]
		ids = ids[n:]
		r, err := c.d.client.Runtime().Invoke(ctx, &group.LookupRequest{GroupId: req.GroupId, UserIds: batch}, "group/LookupMembers")
		if err != nil {
			return nil, err
		}
		for _, m := range r.(*group.MembersResponse).Members {
			if !m.IsBot {
				out.Members = append(out.Members, &group.Member{UserId: m.UserId, Card: m.Card, Name: m.Name, AvatarUrl: m.AvatarUrl})
			}
		}
	}

	c.mu.Lock()
	defer c.mu.Unlock()
	if c.voice != seat || friends && !v.canRemind {
		return nil, errScope
	}
	dest := v.members
	if friends {
		v.friends = make(map[int64]string, len(out.Members))
		dest = v.friends
	}
	visible := out.Members[:0]
	for _, m := range out.Members {
		if _, present := v.members[m.UserId]; present != friends {
			dest[m.UserId] = m.AvatarUrl
			visible = append(visible, m)
		}
	}
	out.Members = visible
	return voiceResponse(out)
}
