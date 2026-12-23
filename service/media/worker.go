package media

import (
	"context"
	"fmt"
	"log/slog"
	"os"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	storage "github.com/nyan233/airim/infra/service/storage/client"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
)

const uploads = storage.UploadTopic

func (s *Server) HandleStorage(ctx context.Context, r *mqpb.DeliveryRequest) (*mqpb.DeliveryResponse, error) {
	msg := r.GetMessage()
	if rpc.HeadersFromContext(ctx).FromService != "mq" || msg.GetTopic() != uploads || r.GetSubscriptionId() != "media-uploads" {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "unexpected upload notification source")
	}
	if (msg.EventType != "storage.uploaded" && msg.EventType != "storage.upload_expired") || msg.SchemaVersion != 1 ||
		len(msg.Payload) != 32 || msg.PartitionKey != string(msg.Payload) || msg.EventId == "" {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid upload notification")
	}

	// Keep the retry durable before acknowledging MQ. Only ConfirmUpload may
	// decide whether the object is complete, expired or still in progress.
	id := string(msg.Payload)
	changed, err := s.db.Raw(ctx, "UPDATE media_files SET next_check_at=? WHERE upload_id=? AND state='uploading'", time.Now().Unix(), id)
	if err != nil {
		return retryUpload(), nil
	}
	ack := &mqpb.DeliveryResponse{Status: &pb.Status{}}
	if changed.RowsAffected == 0 {
		return ack, nil
	}
	select {
	case s.verifyQueue <- id:
		return ack, nil
	default:
		// Backpressure is per delivery. Do not spawn unbounded file readers.
		return retryUpload(), nil
	}
}

func retryUpload() *mqpb.DeliveryResponse {
	return &mqpb.DeliveryResponse{Retryable: true, Status: &pb.Status{Source: ServiceName, Code: int32(pb.ErrorCode_MEDIA_UNAVAILABLE), Message: "upload verification unavailable"}}
}

func subscribe(ctx context.Context, b *mq.Client) error {
	if err := storage.EnsureUploadTopic(ctx, b); err != nil {
		return err
	}
	_, err := b.CreateSubscription(ctx, &mqpb.AdminRequest{SubscriptionConfig: &mqpb.Subscription{Id: "media-uploads", Topic: uploads, TargetService: ServiceName, TargetMethod: "HandleStorage", TimeoutMs: 10000, RetryIntervalMs: 1000, RetryUnknown: true}, OperationId: "storage.uploads.subscription.v1", Reason: "verify completed files"})
	return err
}

func (s *Server) Start(ctx context.Context) {
	ctx = s.startVerifiers(ctx)
	s.workers.Go(func() {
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
	})
}

// File reads can take longer than the subscription RPC. Keep work bounded
// and tied to the service lifetime, independent of the acknowledged request.
func (s *Server) startVerifiers(ctx context.Context) context.Context {
	ctx, s.stopWorkers = context.WithCancel(ctx)
	s.verifyQueue = make(chan string, 32)
	for range 4 {
		s.workers.Go(func() {
			for ctx.Err() == nil {
				select {
				case <-ctx.Done():
					return
				case id := <-s.verifyQueue:
					row, err := db.First[model.Asset](ctx, s.db, eq("upload_id", id), eq("state", "uploading"))
					if err != nil {
						slog.WarnContext(ctx, "load notified upload", "upload_id", id, "error", err)
					} else if row != nil {
						s.checkUpload(ctx, row, 0)
					}
				}
			}
		})
	}
	return ctx
}

func (s *Server) checkUpload(ctx context.Context, r *model.Asset, lease int64) {
	// Finish or cancel this attempt before another worker may take the lease.
	attempt, cancel := context.WithTimeout(ctx, 110*time.Second)
	defer cancel()
	if r.State == "rejected" {
		s.removeRejected(attempt, r)
		return
	}
	if r.State != "verifying" {
		lease = 0
	}
	if _, err := s.verifyFile(attempt, r, lease); err != nil && terminal(r) == nil {
		slog.DebugContext(ctx, "upload verification deferred", "file_id", r.Id, "error", err)
	}
}

// Use one cutoff for the whole run. Claims move records past the cutoff,
// so a full page cannot hide later rows or retry itself in the same run.
func (s *Server) recover(ctx context.Context) (string, error) {
	var uploads, verifications, cleanups int
	cutoff := time.Now().Unix()
	limit := uint32(32)
	for ctx.Err() == nil {
		var rows []model.Asset
		err := s.db.Select(ctx, &rows, db.Query{
			Where: []db.Where{{Column: "next_check_at", Comparison: db.Greater, Value: int64(0)}, {Column: "next_check_at", Comparison: db.LessOrEqual, Value: cutoff}},
			Order: []db.Order{{Column: "next_check_at"}, {Column: "id"}}, Limit: &limit,
		})
		if err != nil {
			return "", err
		}
		for i := range rows {
			r := &rows[i]
			lease := time.Now().Add(2 * time.Minute).Unix()
			changed, err := s.db.Update(ctx, r, db.Set{"next_check_at": lease}, eq("id", r.Id), eq("next_check_at", r.NextCheckAt), eq("state", r.State))
			if err != nil {
				return "", err
			}
			if changed.RowsAffected == 0 {
				continue
			}
			// Count claims, including attempts deferred until a later run.
			switch r.State {
			case "uploading":
				uploads++
			case "verifying":
				verifications++
			case "rejected":
				cleanups++
			}
			s.checkUpload(ctx, r, lease)
		}
		if len(rows) < int(limit) {
			break
		}
	}
	return fmt.Sprintf("复核上传 %d 条，接管验证 %d 条，重试清理 %d 条", uploads, verifications, cleanups), ctx.Err()
}
