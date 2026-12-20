package media

import (
	"context"
	"log/slog"
	"os"
	"time"

	db "github.com/nyan233/airim/infra/database"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	"github.com/nyan233/airim/service/media/client/model"
)

const uploads = "storage.uploads"

func (s *Server) HandleStorage(ctx context.Context, r *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
	msg := r.GetMessage()
	if msg.GetTopic() != uploads || r.GetSubscriptionId() != "media-uploads" ||
		(msg.EventType != "storage.uploaded" && msg.EventType != "storage.upload_expired") || len(msg.Payload) != 32 {
		return &mqpb.DeliveryResponse{}, nil
	}
	// The notification is a hint. Only ConfirmUpload can provide a result.
	_, e := s.db.Raw(ctx, "UPDATE media_files SET next_check_at=? WHERE upload_id=? AND state='uploading'", time.Now().Unix(), string(msg.Payload))
	if e != nil {
		return nil, e
	}
	return &mqpb.DeliveryResponse{}, nil
}

func subscribe(ctx context.Context, b *mq.Client) error {
	_, err := b.CreateTopic(ctx, &mqpb.AdminRequest{TopicConfig: &mqpb.Topic{Name: uploads, Partitions: 1, Mode: mqpb.DeliveryMode_CONCURRENT, MaxInflightPerPartition: 16, MaxBytes: 268435456}, OperationId: "storage.uploads.topic.v1", Reason: "storage upload notifications"})
	if err != nil {
		return err
	}
	_, err = b.CreateSubscription(ctx, &mqpb.AdminRequest{SubscriptionConfig: &mqpb.Subscription{Id: "media-uploads", Topic: uploads, TargetService: ServiceName, TargetMethod: "HandleStorage", TimeoutMs: 10000, RetryIntervalMs: 1000, RetryUnknown: true}, OperationId: "storage.uploads.subscription.v1", Reason: "verify completed files"})
	return err
}

func (s *Server) Start(ctx context.Context) {
	go func() {
		bus := mq.NewClient(os.Getenv("AIRIM_MQ_ADDR"))
		for ctx.Err() == nil {
			if subscribe(ctx, bus) == nil {
				return
			}
			slog.WarnContext(ctx, "media upload subscription deferred")
			select {
			case <-ctx.Done():
				return
			case <-time.After(10 * time.Second):
			}
		}
	}()
	go func() {
		ticker := time.NewTicker(time.Second)
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				if e := s.recover(ctx); e != nil {
					slog.WarnContext(ctx, "media verification will retry")
				}
			}
		}
	}()
}
func (s *Server) recover(ctx context.Context) error {
	now := time.Now().Unix()
	var rows []model.Asset
	limit := uint32(32)
	err := s.db.Select(ctx, &rows, db.Query{Where: []db.Where{{Column: "next_check_at", Comparison: db.Greater, Value: int64(0)}, {Column: "next_check_at", Comparison: db.LessOrEqual, Value: now}}, Order: []db.Order{{Column: "next_check_at"}}, Limit: &limit})
	if err != nil {
		return err
	}
	for i := range rows {
		now = time.Now().Unix()
		r := &rows[i]
		changed, e := s.db.Update(ctx, r, db.Set{"next_check_at": now + 120}, eq("id", r.Id), eq("next_check_at", r.NextCheckAt), eq("state", r.State))
		if e != nil {
			return e
		}
		if changed.RowsAffected == 0 {
			continue
		}
		if r.State == "rejected" {
			s.removeRejected(ctx, r)
			continue
		}
		if r.State == "verifying" {
			// A prior verifier lost its lease. The conditional update above
			// already claimed this retry on behalf of this worker.
			if _, e = s.verifyFile(ctx, r, now+120); e != nil {
				slog.WarnContext(ctx, "media verification deferred", "file_id", r.Id)
			}
			continue
		}
		if _, e = s.verify(ctx, r); e != nil && r.State == "uploading" {
			_, _ = s.db.Update(ctx, r, db.Set{"next_check_at": min(now+6*3600, max(now+120, r.UploadDeadline))}, eq("id", r.Id), eq("state", "uploading"), eq("next_check_at", now+120))
		}
	}
	return nil
}
