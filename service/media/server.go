package media

import (
	"context"
	"crypto/cipher"
	"os"
	"regexp"
	"strings"
	"sync"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/filetransfer"
	"github.com/nyan233/airim/infra/rpc"
	storage "github.com/nyan233/airim/infra/service/storage/client"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
	message "github.com/nyan233/airim/service/message/client"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	timeline "github.com/nyan233/airim/service/timeline/client"
	timelinepb "github.com/nyan233/airim/service/timeline/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

const chunkSize = filetransfer.CipherChunk
const maxSize = filetransfer.MaxSize

var resourceID = regexp.MustCompile("^a_[a-f0-9]{32}$")
var uploadID = regexp.MustCompile("^[A-Za-z0-9_.-]{8,100}$")

type Server struct {
	verifyQueue              chan string
	stopWorkers              context.CancelFunc
	workers                  sync.WaitGroup
	db                       *db.ORM
	users                    *user.Client
	messages                 *message.Client
	timeline                 *timeline.Client
	cipher                   cipher.AEAD
	storage                  storeClient
	applyToken, inspectToken string
}

type storeClient interface {
	ApplyUpload(context.Context, *sp.ApplyUploadRequest) (*sp.ApplyUploadResponse, error)
	ConfirmUpload(context.Context, *sp.UploadRequest) (*sp.UploadResult, error)
	DeleteObject(context.Context, *sp.UploadRequest) (*sp.UploadResult, error)
}

func NewFromEnv(ctx context.Context) (_ *Server, err error) {
	orm, err := db.Open(ctx)
	if err != nil {
		return nil, err
	}
	defer func() {
		if err != nil {
			_ = orm.Close()
		}
	}()
	s := &Server{
		db:       orm,
		users:    user.NewClient(os.Getenv("AIRIM_USER_ADDR")),
		timeline: timeline.NewClient(os.Getenv("AIRIM_TIMELINE_ADDR")),
		messages: message.NewClient(os.Getenv("AIRIM_MESSAGE_ADDR")),
	}
	s.storage = storage.NewClient(os.Getenv("AIRIM_STORAGE_ADDR"))
	if s.applyToken, err = filetransfer.Secret("AIRIM_STORAGE_APPLY_TOKEN"); err != nil {
		return nil, err
	}
	if s.inspectToken, err = filetransfer.Secret("AIRIM_MEDIA_INSPECT_TOKEN"); err != nil {
		return nil, err
	}
	if os.Getenv("AIRIM_MEDIA_STORAGE_KEY") != "" || os.Getenv("AIRIM_MEDIA_STORAGE_KEY_FILE") != "" {
		if s.cipher, err = filetransfer.Envelope("AIRIM_MEDIA_STORAGE_KEY"); err != nil {
			return nil, err
		}
	}
	err = s.db.Migrate(ctx,
		`CREATE TABLE IF NOT EXISTS media_files (id TEXT PRIMARY KEY, owner_id INTEGER NOT NULL,
 request_id TEXT NOT NULL, size INTEGER NOT NULL, media_type TEXT NOT NULL, filename TEXT NOT NULL,
 mode INTEGER NOT NULL, next_chunk INTEGER NOT NULL, ready BOOLEAN NOT NULL,key_id TEXT NOT NULL,
 upload_id TEXT NOT NULL,purpose TEXT NOT NULL,state TEXT NOT NULL,sealed_key TEXT NOT NULL,sealed_auth TEXT NOT NULL,
 file_url TEXT NOT NULL,file_sha256 TEXT NOT NULL,cover_file_id TEXT NOT NULL,thumbnail_url TEXT NOT NULL,
 duration INTEGER NOT NULL,width INTEGER NOT NULL,height INTEGER NOT NULL,next_check_at INTEGER NOT NULL,
 direct BOOLEAN NOT NULL, upload_deadline INTEGER NOT NULL)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS media_file_operation ON media_files(owner_id,request_id)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS media_file_upload ON media_files(upload_id) WHERE upload_id<>''`,
		`CREATE INDEX IF NOT EXISTS media_pending ON media_files(next_check_at) WHERE next_check_at>0`,
		`CREATE TABLE IF NOT EXISTS media_part_hashes (file_id TEXT NOT NULL,part INTEGER NOT NULL,digest TEXT NOT NULL,PRIMARY KEY(file_id,part))`)
	if err != nil {
		return nil, err
	}
	return s, nil
}

func (s *Server) Close() {
	if s.stopWorkers != nil {
		s.stopWorkers()
		s.workers.Wait()
	}
	_ = s.db.Close()
}

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func assetView(row *model.Asset) *pb.Asset {
	size := int64(chunkSize)
	if row.Mode == int64(pb.Mode_MODE_SERVER_ENCRYPTED) {
		size = filetransfer.PlainChunk
	}
	return &pb.Asset{ResourceId: row.Id, FileId: row.Id, Size: row.Size, FileSize: row.Size, MediaType: row.MediaType, FileContentType: row.MediaType,
		Filename: row.Filename, Mode: pb.Mode(row.Mode), Ready: row.Ready, ChunkSize: size, FileSha256: row.FileSha256, FileUrl: row.FileUrl,
		ThumbnailUrl: row.ThumbnailUrl, CoverFileId: row.CoverFileId, Duration: row.Duration, Width: row.Width, Height: row.Height, Purpose: row.Purpose, State: row.State}
}

func (s *Server) user(ctx context.Context, token string) (int64, error) {
	session, err := s.users.Identity(ctx, token)
	return session.GetUserId(), err
}

func findAsset(ctx context.Context, from db.Selector, id string) (*model.Asset, error) {
	if !resourceID.MatchString(id) {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid resource_id")
	}
	row, err := db.First[model.Asset](ctx, from, eq("id", id))
	if err == nil && row == nil {
		err = reject(pb.ErrorCode_MEDIA_NOT_FOUND, "resource not found")
	}
	return row, err
}

func (s *Server) readable(ctx context.Context, req *pb.DownloadRequest) (*model.Asset, error) {
	user, err := s.user(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if !resourceID.MatchString(req.GetResourceId()) {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid resource_id")
	}
	// A scoped read must always satisfy its source's current policy, even
	// when the viewer originally uploaded the asset.
	hasMessage := req.PeerId != 0 || req.GroupId != "" || req.MsgId != 0
	if req.ParentFileId != "" {
		parent, err := s.readable(ctx, &pb.DownloadRequest{SessionToken: req.SessionToken, ResourceId: req.ParentFileId, PostId: req.PostId, PeerId: req.PeerId, GroupId: req.GroupId, MsgId: req.MsgId})
		if err != nil {
			return nil, err
		}
		if parent.CoverFileId != req.ResourceId || req.AvatarUserId != 0 {
			return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "invalid cover reference")
		}
		cover, err := findAsset(ctx, s.db, req.ResourceId)
		if err != nil {
			return nil, err
		}
		if !cover.Ready || cover.Purpose != "cover" || cover.OwnerId != parent.OwnerId {
			return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "unavailable cover")
		}
		return cover, nil
	}
	switch {
	case req.AvatarUserId != 0:
		if hasMessage || req.PostId != "" || req.AvatarUserId < 0 {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "mixed avatar context")
		}
		profile, err := s.users.GetProfile(ctx, &userpb.GetProfileRequest{UserId: req.AvatarUserId})
		if err != nil {
			return nil, err
		}
		if profile.GetProfile().GetAvatarFileId() != req.ResourceId {
			return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "avatar changed")
		}
	case req.PostId != "":
		if hasMessage {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "mixed media context")
		}
		res, err := s.timeline.AuthorizeMedia(ctx, &timelinepb.AuthorizeMediaRequest{ViewerId: user, PostId: req.PostId, ResourceId: req.ResourceId})
		if err != nil {
			return nil, err
		}
		if !res.GetAllowed() {
			return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "media access denied")
		}
	case hasMessage:
		private := req.PeerId > 0 && req.GroupId == ""
		group := req.PeerId == 0 && req.GroupId != ""
		if req.MsgId <= 0 || (!private && !group) {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "message ID and exactly one conversation required")
		}
		res, err := s.messages.AuthorizeMedia(ctx, &messagepb.AuthorizeMediaRequest{
			SessionToken: req.SessionToken, PeerId: req.PeerId, GroupId: req.GroupId, MsgId: req.MsgId, ResourceId: req.ResourceId,
		})
		if err != nil {
			return nil, err
		}
		if !res.GetAllowed() {
			return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "media access denied")
		}
	}
	row, err := findAsset(ctx, s.db, req.ResourceId)
	if err != nil {
		return nil, err
	}
	if req.AvatarUserId == 0 && !hasMessage && req.PostId == "" && row.OwnerId != user {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "media access denied")
	}
	if !row.Ready {
		return s.verify(ctx, row)
	}
	return row, nil
}

func (s *Server) Get(ctx context.Context, req *pb.DownloadRequest) (*pb.AssetResponse, error) {
	row, err := s.readable(ctx, req)
	if err != nil {
		return nil, err
	}
	return s.privateView(row)
}

func (s *Server) DownloadChunk(ctx context.Context, req *pb.DownloadChunkRequest) (*pb.ChunkResponse, error) {
	resource := req.GetResource()
	// Never relay a nested bearer credential from an HTTP request. Direct
	// internal callers retain their pre-existing token contract.
	_, authenticated := rpc.IdentityFromContext(ctx)
	if resource != nil && (authenticated || rpc.HeadersFromContext(ctx).FromService == "gateway" || resource.PostId != "" || req.GetSessionToken() != "") {
		resource = &pb.DownloadRequest{SessionToken: req.GetSessionToken(), ResourceId: resource.ResourceId, PostId: resource.PostId,
			PeerId: resource.PeerId, GroupId: resource.GroupId, MsgId: resource.MsgId, AvatarUserId: resource.AvatarUserId, ParentFileId: resource.ParentFileId}
	}
	row, err := s.readable(ctx, resource)
	if err != nil {
		return nil, err
	}
	index := req.GetIndex()
	if index < 0 || index >= row.NextChunk {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid chunk index")
	}
	data, err := s.readChunk(ctx, row, index)
	return &pb.ChunkResponse{Data: data}, err
}

func (s *Server) CheckAttachment(ctx context.Context, req *pb.CheckAttachmentRequest) (*pb.AssetResponse, error) {
	caller := rpc.HeadersFromContext(ctx).FromService
	if caller != "message" && caller != "timeline" && caller != "user" {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "internal method")
	}
	row, err := findAsset(ctx, s.db, req.GetResourceId())
	if err != nil {
		return nil, err
	}
	if row.OwnerId != req.GetUserId() {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "attachment owner required")
	}
	if (caller == "user" && row.Purpose != "avatar") || (caller != "user" && row.Purpose != "file") {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "file purpose mismatch")
	}
	if !row.Ready {
		row, err = s.verify(ctx, row)
		if err != nil {
			return nil, err
		}
	}
	if caller == "timeline" && (pb.Mode(row.Mode) != pb.Mode_MODE_SERVER_ENCRYPTED || !(strings.HasPrefix(row.MediaType, "image/") || strings.HasPrefix(row.MediaType, "video/"))) {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "timeline requires a verified image or video")
	}
	return &pb.AssetResponse{Asset: assetView(row)}, nil
}

func (s *Server) InspectFile(ctx context.Context, r *pb.InspectFileRequest) (*pb.AssetResponse, error) {
	if !storage.Authorized(s.inspectToken, "inspect", 0, r.GetFileId(), time.Now().Unix()/60, r.GetAuthorization()) {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "admin authorization required")
	}
	row, err := findAsset(ctx, s.db, r.FileId)
	if err != nil {
		return nil, err
	}
	if !row.Ready {
		return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "file not ready")
	}
	return s.privateView(row)
}
