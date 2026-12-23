package admin

import (
	"context"
	"os"
	"time"

	"github.com/nyan233/airim/infra/filetransfer"
	storage "github.com/nyan233/airim/infra/service/storage/client"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/admin/client/pb"
	media "github.com/nyan233/airim/service/media/client"
	mp "github.com/nyan233/airim/service/media/client/pb"
	json "github.com/nyan233/jjs-go"
)

func (s *Server) ManageStorage(ctx context.Context, r *pb.StorageRequest) (*pb.StorageResponse, error) {
	permission := "admin.storage.write"
	switch r.GetAction() {
	case "get", "versions":
		permission = "admin.storage.read"
	case "inspect":
		permission = "admin.media.read"
	case "apply", "confirm":
		permission = "admin.storage.upload"
	}
	actor, err := s.authorize(ctx, r.GetSessionToken(), permission)
	if err != nil {
		return nil, err
	}
	token, err := filetransfer.Secret("AIRIM_STORAGE_ADMIN_TOKEN")
	if err != nil || token == "" {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "storage administration unavailable")
	}
	backend := storage.NewClient(os.Getenv("AIRIM_STORAGE_ADDR"))
	minute := time.Now().Unix() / 60
	var payload any
	switch r.Action {
	case "versions":
		nodes, e := s.discover(ctx, "storage")
		if e != nil {
			return nil, e
		}
		type result struct {
			id      string
			version int64
		}
		results := make(chan result, len(nodes))
		poll, cancel := context.WithTimeout(ctx, 3*time.Second)
		defer cancel()
		for _, node := range nodes {
			go func() {
				status := result{node.ID, -1}
				out, e := storage.NewClient(node.Address).ManageStorage(poll, &sp.ConfigRequest{Action: "version", Authorization: storage.Authorization(token, "version", 0, "", minute)})
				if e == nil {
					status.version = int64(out.Version)
				}
				results <- status
			}()
		}
		versions := make(map[string]int64, len(nodes))
		for range nodes {
			v := <-results
			versions[v.id] = v.version
		}
		payload = versions
	case "get", "test", "save":
		if r.Action != "get" && r.Version == nil || r.Action == "save" && !validReason(r.Reason) {
			return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "version and reason required")
		}
		out, e := backend.ManageStorage(ctx, &sp.ConfigRequest{Action: r.Action, Version: r.GetVersion(), Json: r.Json, Authorization: storage.Authorization(token, r.Action, r.GetVersion(), r.Json, minute)})
		if e != nil {
			return nil, e
		}
		if r.Action == "save" {
			audit(ctx, actor.Id, "update_object_storage", "storage/object_storage", r.Reason)
		}
		return &pb.StorageResponse{Json: out.Json, Version: out.Version}, nil
	case "apply":
		payload, err = backend.ApplyUpload(ctx, &sp.ApplyUploadRequest{Scope: "admin", Purpose: "public", MediaType: r.MediaType, ExpectedBytes: r.Size, RequestId: r.RequestId, ApplyToken: token})
	case "confirm":
		payload, err = backend.ConfirmUpload(ctx, &sp.UploadRequest{Scope: "admin", UploadId: r.UploadId, ApplyToken: token, Etags: r.Etags})
	case "inspect":
		if !validReason(r.Reason) {
			return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "access reason required")
		}
		token, err = filetransfer.Secret("AIRIM_MEDIA_INSPECT_TOKEN")
		if err != nil || token == "" {
			return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "file inspection unavailable")
		}

		payload, err = media.NewClient(os.Getenv("AIRIM_MEDIA_ADDR")).InspectFile(ctx, &mp.InspectFileRequest{FileId: r.FileId, Authorization: storage.Authorization(token, "inspect", 0, r.FileId, minute)})
		action := "inspect_im_file"
		if err != nil {
			action = "inspect_im_file_failed"
		}
		audit(ctx, actor.Id, action, r.FileId, r.Reason)
	default:
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "unknown action")
	}
	if err != nil {
		return nil, err
	}
	b, err := json.Marshal(payload)
	return &pb.StorageResponse{Json: string(b)}, err
}
