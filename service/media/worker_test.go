package media

import (
	"context"
	"fmt"
	"testing"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/database/dbtest"
	"github.com/nyan233/airim/infra/rpc"
	cron "github.com/nyan233/airim/infra/service/cronjob/client"
	cronpb "github.com/nyan233/airim/infra/service/cronjob/client/pb"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
)

func storageDelivery(id, kind string) *mqpb.DeliveryRequest {
	return &mqpb.DeliveryRequest{SubscriptionId: "media-uploads", Message: &mqpb.Message{
		Topic: uploads, EventId: kind + "-" + id, EventType: kind, Payload: []byte(id), PartitionKey: id, SchemaVersion: 1,
	}}
}

type expiredStore struct {
	storeClient
	expired int
	removed int
}

func (o *expiredStore) ConfirmUpload(context.Context, *sp.UploadRequest) (*sp.UploadResult, error) {
	o.expired++
	return &sp.UploadResult{State: "expired"}, nil
}
func (o *expiredStore) DeleteObject(context.Context, *sp.UploadRequest) (*sp.UploadResult, error) {
	o.removed++
	return &sp.UploadResult{State: "deleted"}, nil
}

func TestRecoveryCronJobDrainsDuePages(t *testing.T) {
	dbtest.Isolate(t)
	s, err := NewFromEnv(t.Context())
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	store := new(expiredStore)
	s.storage = store
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "cronjob"})
	now := time.Now().Unix()
	for i := range 38 {
		row := &model.Asset{Id: fmt.Sprintf("a_%032x", i), OwnerId: 1, RequestId: fmt.Sprint(i), UploadId: fmt.Sprintf("%032x", i), State: "uploading", NextCheckAt: now - 1}
		switch i {
		case 34:
			row.State = "verifying"
		case 35:
			row.State = "rejected"
		case 36:
			row.State = "verifying"
			row.NextCheckAt = now + 3600
		case 37:
			row.Ready = true
			row.State = "ready"
			row.NextCheckAt = 0
		}
		if _, err = s.db.Insert(ctx, row); err != nil {
			t.Fatal(err)
		}
	}
	req := &cronpb.ExecuteRequest{JobKey: cron.RecoverMedia, JobType: cron.RecoverMedia, RunId: "recovery", ExecutorCount: 1, Attempt: 1, Params: "{}", DeadlineMs: time.Now().Add(time.Minute).UnixMilli()}
	if _, err = s.ExecuteCronJob(t.Context(), req); err == nil {
		t.Fatal("untrusted caller")
	}
	for _, want := range []string{"复核上传 34 条，接管验证 1 条，重试清理 1 条", "复核上传 0 条，接管验证 0 条，重试清理 0 条"} {
		out, err := s.ExecuteCronJob(ctx, req)
		if err != nil || out.RPCError() != nil || out.Result != want {
			t.Fatal(err, out)
		}
	}
	if store.expired != 35 || store.removed != 1 {
		t.Fatalf("confirmed %d, deleted %d", store.expired, store.removed)
	}
	row, e := db.First[model.Asset](ctx, s.db, eq("request_id", "36"))
	if e != nil || row.State != "verifying" || row.NextCheckAt != now+3600 {
		t.Fatal("stole active lease", e, row)
	}
}

func TestStorageHandoffRecoversAfterLostWorker(t *testing.T) {
	dbtest.Isolate(t)
	s, err := NewFromEnv(t.Context())
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	o := attachStore(t, s)
	ctx := rpc.WithIdentity(t.Context(), rpc.Identity{Type: "user", Key: "1", RBACKey: "im:1"})
	g, err := s.PreUpload(ctx, &pb.BeginUploadRequest{RequestId: "lost-worker", Size: 4, Mode: pb.Mode_MODE_CLIENT_ENCRYPTED, MediaType: "application/octet-stream"})
	if err != nil {
		t.Fatal(err)
	}
	part := g.Parts[0]
	if err = putPart(ctx, &sp.Part{Size: part.Size, UploadUrl: part.UploadUrl}, []byte("test")); err != nil {
		t.Fatal(err)
	}
	// Pre-upgrade uploads may still have a distant fallback deadline.
	if _, err = s.db.Update(ctx, &model.Asset{}, db.Set{"next_check_at": time.Now().Add(time.Hour).Unix()}, eq("id", g.Asset.FileId)); err != nil {
		t.Fatal(err)
	}
	event := storageDelivery(g.UploadId, "storage.uploaded")
	if _, err = s.HandleStorage(ctx, event); err == nil {
		t.Fatal("untrusted event")
	}
	mqCtx := rpc.WithHeaders(ctx, rpc.Headers{FromService: "mq"})
	// A saturated node requests redelivery. Simulate process loss after the
	// second delivery is admitted, before any in-memory worker can run.
	if ack, e := s.HandleStorage(mqCtx, event); e != nil || !ack.GetRetryable() || ack.Status.Code == 0 {
		t.Fatal(ack, e)
	}
	s.verifyQueue = make(chan string, 1)
	if ack, e := s.HandleStorage(mqCtx, event); e != nil || ack.GetStatus() == nil || ack.Status.Code != 0 || len(s.verifyQueue) != 1 {
		t.Fatal(ack, e)
	}
	if _, err = s.recover(ctx); err != nil {
		t.Fatal(err)
	}
	if _, err = s.recover(ctx); err != nil {
		t.Fatal(err)
	}
	row, e := findAsset(ctx, s.db, g.Asset.FileId)
	if e != nil || !row.Ready || o.reads != 1 {
		t.Fatal("missing fallback or duplicate download", e, row, o.reads)
	}
}
