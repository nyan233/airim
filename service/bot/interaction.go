package bot

import (
	"context"
	"fmt"
	"regexp"
	"strings"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/service/bot/client/model"
	"github.com/nyan233/airim/service/bot/client/pb"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	grouppb "github.com/nyan233/airim/service/group/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

var commandName = regexp.MustCompile("^[a-z][a-z0-9_]{0,31}$")

func menu(b *model.Bot) (*pb.MenuResponse, error) {
	out := &pb.MenuResponse{}
	for _, raw := range [][]byte{b.Commands, b.Menu} {
		if err := (proto.UnmarshalOptions{Merge: true}).Unmarshal(raw, out); err != nil {
			return nil, err
		}
	}
	return out, nil
}

func (s *Server) SetCommands(ctx context.Context, r *pb.MenuRequest) (*pb.MenuResponse, error) {
	if len(r.Commands) > 64 {
		return nil, invalid("too many commands")
	}
	seen := map[string]bool{}
	for _, c := range r.Commands {
		if !commandName.MatchString(c.GetName()) || seen[c.Name] || len(c.Description) > 256 {
			return nil, invalid("invalid or duplicate command")
		}
		seen[c.Name] = true
	}
	return s.setInteraction(ctx, r.SessionToken, "commands", &pb.MenuResponse{Commands: r.Commands})
}

func (s *Server) SetMenu(ctx context.Context, r *pb.MenuRequest) (*pb.MenuResponse, error) {
	if len(r.Menu) > 16 {
		return nil, invalid("too many buttons")
	}
	seen := map[string]bool{}
	for _, c := range r.Menu {
		if strings.TrimSpace(c.GetTitle()) == "" || len(c.Title) > 96 || c.Value == "" || len(c.Value) > 128 || seen[c.Value] {
			return nil, invalid("invalid or duplicate button")
		}
		seen[c.Value] = true
	}
	return s.setInteraction(ctx, r.SessionToken, "menu", &pb.MenuResponse{Menu: r.Menu})
}

func (s *Server) setInteraction(ctx context.Context, tok, field string, value *pb.MenuResponse) (*pb.MenuResponse, error) {
	b, _, err := s.program(ctx, tok)
	if err != nil {
		return nil, err
	}
	raw, err := proto.Marshal(value)
	if err != nil {
		return nil, err
	}
	res, err := s.db.Update(ctx, b, db.Set{field: raw}, eq("id", b.Id), eq("epoch", b.Epoch))
	if err != nil {
		return nil, err
	}
	if res.RowsAffected != 1 {
		return nil, conflict()
	}
	return s.GetCommands(ctx, &pb.SessionRequest{SessionToken: tok})
}

func (s *Server) GetCommands(ctx context.Context, r *pb.SessionRequest) (*pb.MenuResponse, error) {
	b, _, err := s.program(ctx, r.SessionToken)
	if err != nil {
		return nil, err
	}
	return menu(b)
}

func (s *Server) checkInteraction(ctx context.Context, d destination, actor int64) error {
	if d.install.Mode == int64(pb.ReceiveMode_NONE) {
		return forbidden()
	}
	if g := d.install.GroupId; g != "" {
		for _, u := range []int64{actor, d.bot.UserId} {
			a, err := s.groups.CheckAccess(ctx, &grouppb.AccessRequest{UserId: u, GroupId: g})
			if err != nil {
				return err
			}
			if !a.CanRead || u == actor && !a.CanSend {
				return forbidden()
			}
		}
		return nil
	}
	if actor != d.install.TargetId {
		return forbidden()
	}
	c, err := s.contacts.CheckRelationship(ctx, &contactpb.RelationshipRequest{UserId: actor, PeerId: d.bot.UserId})
	if err != nil {
		return err
	}
	if !c.Accepted {
		return forbidden()
	}
	p, err := s.users.GetChatPolicy(ctx, &userpb.ChatPolicyRequest{UserId: actor, PeerId: d.bot.UserId})
	if err != nil {
		return err
	}
	if p.Blocked {
		return forbidden()
	}
	return nil
}

func (s *Server) interaction(ctx context.Context, r *pb.InteractionRequest) (destination, int64, *pb.MenuResponse, error) {
	i, actor, err := s.authorize(ctx, r.SessionToken, r.InstallationId, false)
	if err != nil {
		return destination{}, 0, nil, err
	}
	b, m, err := liveBot(ctx, s.db, i.BotId)
	if err != nil {
		return destination{}, 0, nil, err
	}
	d := destination{b, m, i}
	if err = s.checkInteraction(ctx, d, actor); err != nil {
		return d, 0, nil, err
	}
	out, err := menu(b)
	return d, actor, out, err
}

func (s *Server) GetInteractions(ctx context.Context, r *pb.InteractionRequest) (*pb.MenuResponse, error) {
	_, _, out, err := s.interaction(ctx, r)
	return out, err
}

func (s *Server) InvokeCommand(ctx context.Context, r *pb.InteractionRequest) (*pb.InteractionResponse, error) {
	return s.invoke(ctx, r, "interaction.command")
}

func (s *Server) InvokeCallback(ctx context.Context, r *pb.InteractionRequest) (*pb.InteractionResponse, error) {
	return s.invoke(ctx, r, "interaction.callback")
}

func (s *Server) invoke(ctx context.Context, r *pb.InteractionRequest, kind string) (*pb.InteractionResponse, error) {
	if r.RequestId == "" || len(r.RequestId) > 128 || len(r.Arguments) > 2048 {
		return nil, invalid("invalid interaction")
	}
	d, actor, list, err := s.interaction(ctx, r)
	if err != nil {
		return nil, err
	}
	if d.bot.WebhookUrl == "" {
		return nil, unavailable()
	}
	found := false
	if kind == "interaction.command" {
		for _, v := range list.Commands {
			if v.Name == r.Name {
				found = true
			}
		}
	} else {
		for _, v := range list.Menu {
			if v.Value == r.Name && r.Arguments == "" {
				found = true
			}
		}
	}
	if !found {
		return nil, notFound()
	}
	raw, err := proto.Marshal(&pb.InteractionRequest{Name: r.Name, Arguments: r.Arguments})
	if err != nil {
		return nil, err
	}
	out := &pb.InteractionResponse{}
	err = s.deliveryTx(ctx, func(tx *db.Tx) error {
		v, _, e := enqueue(ctx, tx, d, model.Delivery{RecordKey: fmt.Sprintf("%s/%d/%s", kind, actor, r.RequestId), EventType: kind, ActorId: actor, Payload: raw})
		if e == nil && v != nil {
			out.EventId = v.EventId
		}
		return e
	})
	return out, err
}

func (s *Server) GetMenu(ctx context.Context, req *pb.SessionRequest) (*pb.MenuResponse, error) {
	return s.GetCommands(ctx, req)
}

func (s *Server) DeleteCommands(ctx context.Context, req *pb.SessionRequest) (*pb.MenuResponse, error) {
	return s.SetCommands(ctx, &pb.MenuRequest{SessionToken: req.SessionToken})
}

func (s *Server) DeleteMenu(ctx context.Context, req *pb.SessionRequest) (*pb.MenuResponse, error) {
	return s.SetMenu(ctx, &pb.MenuRequest{SessionToken: req.SessionToken})
}
