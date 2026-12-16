package user

import (
	"context"
	"errors"
	"fmt"
	"hash/fnv"
	"log/slog"
	"os"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
	"google.golang.org/protobuf/proto"
)

const presenceSubscription = "user.mqtt-presence.v1"

// The subscription is durable and shared by all user replicas. MQTT owns
// topic creation and can start later than user.
func (s *Server) StartPresence(ctx context.Context) {
	go func() {
		bus := mq.NewClient(os.Getenv("AIRIM_MQ_ADDR"))
		for ctx.Err() == nil {
			if err := subscribePresence(ctx, bus); err == nil {
				return
			} else {
				slog.WarnContext(ctx, "user presence subscription unavailable", "error", err)
			}
			select {
			case <-ctx.Done():
				return
			case <-time.After(2 * time.Second):
			}
		}
	}()
}

func subscribePresence(ctx context.Context, bus *mq.Client) error {
	req := &mqpb.AdminRequest{SubscriptionId: presenceSubscription}
	reply, err := bus.GetSubscription(ctx, req)
	var remote *rpc.RemoteError
	if errors.As(err, &remote) && remote.Source == "mq" && remote.Code == int32(mqpb.ErrorCode_MQ_NOT_FOUND) {
		_, err = bus.CreateSubscription(ctx, &mqpb.AdminRequest{
			OperationId: "subscribe-user-presence-v1", Reason: "initialize presence consumer",
			SubscriptionConfig: &mqpb.Subscription{Id: presenceSubscription, Topic: mqtt.PresenceTopic, TargetService: ServiceName, TargetMethod: "HandleDevicePresence", TimeoutMs: 5000, RetryIntervalMs: 1000},
		})
		if err != nil {
			return err
		}
		reply, err = bus.GetSubscription(ctx, req)
	}
	if err != nil {
		return err
	}
	if len(reply.Subscriptions) != 1 {
		return errors.New("missing MQTT presence subscription")
	}
	sub := reply.Subscriptions[0]
	if sub.Topic != mqtt.PresenceTopic || sub.TargetService != ServiceName || sub.TargetMethod != "HandleDevicePresence" || len(sub.ReplayRanges) != 0 {
		return fmt.Errorf("unexpected target for subscription %s", presenceSubscription)
	}
	return nil
}

func decodePresence(req *mqpb.DeliveryRequest) (*mqttpb.DevicePresenceEvent, error) {
	msg := req.GetMessage()
	e := new(mqttpb.DevicePresenceEvent)
	if req.GetSubscriptionId() != presenceSubscription || msg.GetTopic() != mqtt.PresenceTopic || msg.SchemaVersion != 1 || proto.Unmarshal(msg.Payload, e) != nil {
		return nil, ErrInvalidArgument
	}
	h := fnv.New32a()
	_, _ = h.Write([]byte(e.DeviceId))
	if e.UserId <= 0 || !mqtt.DeviceIDPattern.MatchString(e.DeviceId) || e.DeviceId != msg.PartitionKey || e.ConnectionId == "" || e.NodeId == "" || e.PresenceVersion <= 0 ||
		e.EventId == "" || e.EventId != msg.EventId || e.EventType.String() != msg.EventType || e.ShardSeq <= 0 || e.ShardId != req.Partition || e.ShardId != h.Sum32()%mqtt.PresencePartitions ||
		(e.EventType != mqttpb.PresenceType_DEVICE_ONLINE && e.EventType != mqttpb.PresenceType_DEVICE_OFFLINE) {
		return nil, ErrInvalidArgument
	}
	return e, nil
}

func (s *Server) HandleDevicePresence(ctx context.Context, req *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "mq" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "MQ delivery required")
	}
	e, err := decodePresence(req)
	if err != nil {
		return nil, err
	}
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		shard := int64(e.ShardId)
		last, err := db.First[model.PresenceCursor](ctx, tx, equals("shard_id", shard))
		if err != nil {
			return err
		}
		if advance, err := advancePresence(last, e); err != nil || !advance {
			return err
		}
		route := &model.DeviceRoute{DeviceId: e.DeviceId, UserId: e.UserId, NodeId: e.NodeId, ConnectionId: e.ConnectionId, PresenceVersion: e.PresenceVersion, Online: e.EventType == mqttpb.PresenceType_DEVICE_ONLINE}
		if err := saveRoute(ctx, tx, route); err != nil {
			return err
		}
		if last == nil {
			_, err = tx.Insert(ctx, &model.PresenceCursor{ShardId: shard, ShardSeq: e.ShardSeq, EventId: e.EventId})
		} else {
			_, err = tx.Update(ctx, last, db.Set{"shard_seq": e.ShardSeq, "event_id": e.EventId}, equals("shard_id", shard))
		}
		return err
	})
	if err != nil {
		slog.WarnContext(ctx, "cannot commit device presence", "event_id", e.EventId, "error", err)
		return &mqpb.DeliveryResponse{Retryable: true, Status: &mqpb.Status{Source: ServiceName, Code: int32(pb.ErrorCode_USER_PRESENCE_BUSY), Message: "cannot commit device presence"}}, nil
	}
	return &mqpb.DeliveryResponse{Status: &mqpb.Status{Source: ServiceName}}, nil
}

// MQ may replay a committed delivery after an acknowledgement was lost.
// A conflicting event at the cursor or a gap cannot advance this shard.
func advancePresence(last *model.PresenceCursor, e *mqttpb.DevicePresenceEvent) (bool, error) {
	var seq int64
	if last != nil {
		seq = last.ShardSeq
		if e.ShardSeq < seq || (e.ShardSeq == seq && e.EventId == last.EventId) {
			return false, nil
		}
	}
	if e.ShardSeq != seq+1 {
		return false, fmt.Errorf("presence shard %d expected %d, got %d", e.ShardId, seq+1, e.ShardSeq)
	}
	return true, nil
}

// Retain offline versions so delayed or replayed events cannot resurrect a
// connection. A late disconnect may only describe its own generation.
func saveRoute(ctx context.Context, tx *db.Tx, next *model.DeviceRoute) error {
	current, err := db.First[model.DeviceRoute](ctx, tx, equals("device_id", next.DeviceId))
	if err != nil {
		return err
	}
	if current == nil {
		_, err = tx.Insert(ctx, next)
		return err
	}
	if current.UserId != next.UserId {
		return ErrConflict
	}
	if !replacesRoute(current, next) {
		return nil
	}
	_, err = tx.Update(ctx, current, db.Set{"online": next.Online, "node_id": next.NodeId, "connection_id": next.ConnectionId, "presence_version": next.PresenceVersion}, equals("device_id", next.DeviceId))
	return err
}

func replacesRoute(current, next *model.DeviceRoute) bool {
	return next.PresenceVersion > current.PresenceVersion && (next.Online || !current.Online ||
		(current.NodeId == next.NodeId && current.ConnectionId == next.ConnectionId))
}

func (s *Server) ListDeviceRoutes(ctx context.Context, req *pb.DeviceRoutesRequest) (*pb.DeviceRoutesResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "internal method")
	}
	if req.GetUserId() <= 0 || req.AfterDeviceId != "" && !mqtt.DeviceIDPattern.MatchString(req.AfterDeviceId) {
		return nil, ErrInvalidArgument
	}
	result := &pb.DeviceRoutesResponse{}
	now := s.now().Unix()
	err := s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		var rows []model.DeviceRoute
		limit := uint32(101)
		if err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{equals("user_id", req.UserId), {Column: "device_id", Comparison: db.Greater, Value: req.AfterDeviceId}}, Order: []db.Order{{Column: "device_id"}}, Limit: &limit}); err != nil {
			return err
		}
		if len(rows) > 100 {
			result.NextAfterDeviceId = rows[99].DeviceId
			rows = rows[:100]
		}
		if len(rows) == 0 && req.AfterDeviceId == "" {
			result.NeedsRefresh = true
		}
		for _, row := range rows {
			session, err := db.First[model.SessionDevice](ctx, tx, equals("device_id", row.DeviceId), db.Where{Column: "expires_at", Comparison: db.Greater, Value: now})
			if err != nil {
				return err
			}
			if session == nil {
				continue
			}
			if !row.Online {
				result.NeedsRefresh = true
				continue
			}
			result.Routes = append(result.Routes, &pb.DeviceRoute{DeviceId: row.DeviceId, NodeId: row.NodeId, ConnectionId: row.ConnectionId, PresenceVersion: row.PresenceVersion})
		}
		return nil
	})
	return result, err
}
