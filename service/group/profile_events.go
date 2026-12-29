package group

import (
	"context"
	"fmt"
	"log/slog"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mp "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/group/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"google.golang.org/protobuf/proto"
)

// Best-effort invalidation after commit. Clients reload on reconnect and
// periodically, so a slow broker must not stall group mutations.
func (s *Server) NotifyProfiles(ctx context.Context) {
	for {
		select {
		case <-ctx.Done():
			return
		case g := <-s.profileChanges:
			call, cancel := context.WithTimeout(ctx, 5*time.Second)
			err := s.notifyProfile(call, g)
			cancel()
			if err != nil && ctx.Err() == nil {
				slog.WarnContext(ctx, "group profile hint failed", "error", err)
			}
		}
	}
}
func (s *Server) notifyProfile(ctx context.Context, g *pb.Group) error {
	data, err := proto.Marshal(g)
	if err != nil {
		return err
	}
	hint := &mp.Notification{EventId: fmt.Sprintf("group-%s-%d", g.GroupId, g.Revision), EventType: "group.profile.changed", SchemaVersion: 1, Payload: data}
	targets, err := s.ResolvePushTargets(ctx, &pb.PushTargetsRequest{GroupIds: []string{g.GroupId}})
	if err != nil {
		return err
	}
	target := targets.Groups[g.GroupId]
	if target == nil {
		return nil
	}
	if target.Subscription {
		nodes, err := rpc.Discover(ctx, "mqtt")
		if err != nil {
			return err
		}
		for _, node := range nodes {
			_, err = mqtt.NewClient(node.Address).PublishSubscription(ctx, &mp.PublishSubscriptionRequest{NodeId: node.ID, Namespace: "group", Topic: g.GroupId, Notification: hint})
			if err != nil {
				return err
			}
		}
		return nil
	}
	var after int64
	for {
		ids := target.UserIds
		if target.Paginated {
			page, err := s.ListDeliveryMembers(ctx, &pb.DeliveryRequest{GroupId: g.GroupId, AfterUserId: after, Limit: 100})
			if err != nil {
				return err
			}
			ids, after = page.UserIds, page.NextUserId
		}
		jobs := make([]user.Hint, 0, len(ids))
		for _, uid := range ids {
			jobs = append(jobs, user.Hint{UserID: uid, Notification: hint})
		}
		for _, err := range user.PublishHints(ctx, s.mqtt, s.users, jobs) {
			if err != nil {
				return err
			}
		}
		if after == 0 {
			return nil
		}
	}
}
