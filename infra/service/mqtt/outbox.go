package main

import (
	"context"
	"errors"
	"log/slog"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	mqclient "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"google.golang.org/protobuf/proto"
)

func ensurePresenceTopic(ctx context.Context, client *mqclient.Client) error {
	reply, err := client.GetTopic(ctx, &mqpb.AdminRequest{Topic: mqttclient.PresenceTopic})
	var remote *rpc.RemoteError
	if errors.As(err, &remote) && remote.Source == "mq" && remote.Code == int32(mqpb.ErrorCode_MQ_NOT_FOUND) {
		_, err = client.CreateTopic(ctx, &mqpb.AdminRequest{TopicConfig: &mqpb.Topic{Name: mqttclient.PresenceTopic, Partitions: mqttclient.PresencePartitions, Mode: mqpb.DeliveryMode_ORDERED, MaxInflightPerPartition: 1, MaxBytes: 1 << 30}, OperationId: "mqtt-presence-topic-v1", Reason: "initialize MQTT device presence events"})
		if err != nil {
			return err
		}
		reply, err = client.GetTopic(ctx, &mqpb.AdminRequest{Topic: mqttclient.PresenceTopic})
	}
	if err != nil {
		return err
	}
	if len(reply.Topics) != 1 || reply.Topics[0].Partitions != mqttclient.PresencePartitions || reply.Topics[0].Mode != mqpb.DeliveryMode_ORDERED || reply.Topics[0].MaxInflightPerPartition != 1 {
		return errors.New("MQTT presence topic must use the required ordered partition layout")
	}
	return nil
}

func (s *Server) startOutbox(ctx context.Context, client *mqclient.Client) <-chan struct{} {
	done := make(chan struct{})
	var workers sync.WaitGroup
	workers.Add(1)
	go func() { defer workers.Done(); s.maintainLeases(ctx) }()
	for shard := uint32(0); shard < mqttclient.PresencePartitions; shard++ {
		workers.Add(1)
		go func(shard uint32) {
			defer workers.Done()
			lastLog := time.Time{}
			for ctx.Err() == nil {
				pendingCtx, cancel := context.WithTimeout(ctx, 5*time.Second)
				row, err := s.store.pending(pendingCtx, shard)
				cancel()
				if err != nil && !errors.Is(err, errPublisherBusy) {
					if ctx.Err() != nil {
						return
					}
					s.mu.Lock()
					s.failLocked(err)
					s.mu.Unlock()
					return
				}
				if row != nil {
					msg := new(mqpb.Message)
					if err = proto.Unmarshal(row.Message, msg); err != nil {
						s.mu.Lock()
						s.failLocked(err)
						s.mu.Unlock()
						return
					}
					publishCtx, restoreErr := mqclient.RestoreMessageContext(ctx, msg)
					if restoreErr != nil {
						s.mu.Lock()
						s.failLocked(restoreErr)
						s.mu.Unlock()
						return
					}
					publishCtx, stop := context.WithTimeout(publishCtx, 5*time.Second)
					_, err = client.Publish(publishCtx, &mqpb.PublishRequest{Message: msg})
					stop()
					if err == nil {
						ackCtx, stop := context.WithTimeout(ctx, 5*time.Second)
						err = s.store.acknowledge(ackCtx, row)
						stop()
						if err != nil {
							if ctx.Err() != nil {
								return
							}
							s.mu.Lock()
							s.failLocked(err)
							s.mu.Unlock()
							return
						}
						continue
					}
					if time.Since(lastLog) >= 30*time.Second {
						slog.WarnContext(publishCtx, "mqtt presence publish waiting", "shard", shard, "event_id", row.EventId, "error", err)
						lastLog = time.Now()
					}
				}
				select {
				case <-ctx.Done():
					return
				case <-time.After(time.Second):
				}
			}
		}(shard)
	}
	workers.Add(1)
	go func() {
		defer workers.Done()
		tick := time.NewTicker(time.Minute)
		defer tick.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-tick.C:
				poll, cancel := context.WithTimeout(ctx, 5*time.Second)
				err := s.store.cleanupNonces(poll)
				cancel()
				if err != nil && ctx.Err() == nil {
					s.mu.Lock()
					s.failLocked(err)
					s.mu.Unlock()
					return
				}
			}
		}
	}()
	go func() { workers.Wait(); close(done) }()
	return done
}
