package client

import (
	"context"

	mq "github.com/nyan233/airim/infra/service/mq/client"
	"github.com/nyan233/airim/infra/service/mq/client/pb"
)

const UploadTopic = "storage.uploads"

// Both the publisher and the subscriber may start first. Preserve the original
// topic operation ID and configuration on upgrades.
func EnsureUploadTopic(ctx context.Context, bus mq.TopicPublisher) error {
	_, err := bus.CreateTopic(ctx, &pb.AdminRequest{
		TopicConfig: &pb.Topic{Name: UploadTopic, Partitions: 1, Mode: pb.DeliveryMode_CONCURRENT, MaxInflightPerPartition: 16, MaxBytes: 256 << 20},
		OperationId: "storage.uploads.topic.v1", Reason: "storage upload notifications",
	})
	return err
}
