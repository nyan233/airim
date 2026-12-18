package media

import (
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/sha256"
	"encoding/base64"
	"fmt"
	"net/http"
	"os"
	"regexp"
	"strings"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
	message "github.com/nyan233/airim/service/message/client"
	messagepb "github.com/nyan233/airim/service/message/client/pb"
	timeline "github.com/nyan233/airim/service/timeline/client"
	timelinepb "github.com/nyan233/airim/service/timeline/client/pb"
	user "github.com/nyan233/airim/service/user/client"
)

const chunkSize = 192 << 10
const maxSize = 100 << 20

var resourceID = regexp.MustCompile("^a_[a-f0-9]{32}$")
var uploadID = regexp.MustCompile("^[A-Za-z0-9_.-]{8,100}$")

type Server struct {
	db       *db.ORM
	users    *user.Client
	messages *message.Client
	timeline *timeline.Client
	cipher   cipher.AEAD
	keyID    string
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
	if raw := os.Getenv("AIRIM_MEDIA_STORAGE_KEY"); raw != "" {
		key, err := base64.StdEncoding.DecodeString(raw)
		if err != nil || len(key) != 32 {
			return nil, fmt.Errorf("AIRIM_MEDIA_STORAGE_KEY must contain 32 base64-encoded bytes")
		}
		block, err := aes.NewCipher(key)
		if err != nil {
			return nil, err
		}
		s.cipher, err = cipher.NewGCMWithRandomNonce(block)
		if err != nil {
			return nil, err
		}
		s.keyID = fmt.Sprintf("%x", sha256.Sum256(key))
	}
	err = s.db.Migrate(ctx,
		`CREATE TABLE IF NOT EXISTS media_assets (id TEXT PRIMARY KEY, owner_id INTEGER NOT NULL,
			request_id TEXT NOT NULL, size INTEGER NOT NULL, media_type TEXT NOT NULL, filename TEXT NOT NULL,
			mode INTEGER NOT NULL, next_chunk INTEGER NOT NULL, ready BOOLEAN NOT NULL, key_id TEXT NOT NULL)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS media_upload_operation ON media_assets(owner_id, request_id)`,
		`CREATE TABLE IF NOT EXISTS media_chunks (record_key TEXT PRIMARY KEY, data BLOB NOT NULL)`,
	)
	if err != nil {
		return nil, err
	}
	return s, nil
}

func (s *Server) Close() { _ = s.db.Close() }

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func assetView(row *model.Asset) *pb.Asset {
	return &pb.Asset{ResourceId: row.Id, Size: row.Size, MediaType: row.MediaType, Filename: row.Filename,
		Mode: pb.Mode(row.Mode), Ready: row.Ready, ChunkSize: chunkSize}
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
	if req.GetPostId() != "" {
		if req.PeerId != 0 || req.GroupId != "" || req.MsgId != 0 {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "mixed media context")
		}
		res, err := s.timeline.AuthorizeMedia(ctx, &timelinepb.AuthorizeMediaRequest{ViewerId: user, PostId: req.PostId, ResourceId: req.ResourceId})
		if err != nil {
			return nil, err
		}
		if !res.GetAllowed() {
			return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "media access denied")
		}
	}
	row, err := findAsset(ctx, s.db, req.GetResourceId())
	if err != nil {
		return nil, err
	}
	if req.GetPostId() == "" && user != row.OwnerId {
		res, err := s.messages.AuthorizeMedia(ctx, &messagepb.AuthorizeMediaRequest{
			SessionToken: req.GetSessionToken(), PeerId: req.GetPeerId(), GroupId: req.GetGroupId(), MsgId: req.GetMsgId(), ResourceId: row.Id,
		})
		if err != nil {
			return nil, err
		}
		if !res.Allowed {
			return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "media access denied")
		}
	}
	if !row.Ready {
		return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "upload not complete")
	}
	return row, nil
}

func (s *Server) Get(ctx context.Context, req *pb.DownloadRequest) (*pb.AssetResponse, error) {
	row, err := s.readable(ctx, req)
	if err != nil {
		return nil, err
	}
	return &pb.AssetResponse{Asset: assetView(row)}, nil
}

func (s *Server) DownloadChunk(ctx context.Context, req *pb.DownloadChunkRequest) (*pb.ChunkResponse, error) {
	resource := req.GetResource()
	// Never relay a nested bearer credential from an HTTP request. Direct
	// internal callers retain their pre-existing token contract.
	_, authenticated := rpc.IdentityFromContext(ctx)
	if resource != nil && (authenticated || rpc.HeadersFromContext(ctx).FromService == "gateway" || resource.PostId != "" || req.GetSessionToken() != "") {
		resource = &pb.DownloadRequest{SessionToken: req.GetSessionToken(), ResourceId: resource.ResourceId, PostId: resource.PostId,
			PeerId: resource.PeerId, GroupId: resource.GroupId, MsgId: resource.MsgId}
	}
	row, err := s.readable(ctx, resource)
	if err != nil {
		return nil, err
	}
	index := req.GetIndex()
	if index < 0 || index >= row.NextChunk {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid chunk index")
	}
	id := chunkKey(row.Id, index)
	stored, err := db.First[model.Chunk](ctx, s.db, eq("record_key", id))
	if err != nil {
		return nil, err
	}
	if stored == nil {
		return nil, fmt.Errorf("missing completed media chunk %s", id)
	}
	data, err := s.open(row, stored)
	return &pb.ChunkResponse{Data: data}, err
}

func (s *Server) CheckAttachment(ctx context.Context, req *pb.CheckAttachmentRequest) (*pb.AssetResponse, error) {
	caller := rpc.HeadersFromContext(ctx).FromService
	if caller != "message" && caller != "timeline" {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "internal method")
	}
	row, err := findAsset(ctx, s.db, req.GetResourceId())
	if err != nil {
		return nil, err
	}
	if row.OwnerId != req.GetUserId() {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "attachment owner required")
	}
	if !row.Ready {
		return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "upload not complete")
	}
	if caller == "timeline" {
		if pb.Mode(row.Mode) != pb.Mode_MODE_SERVER_ENCRYPTED {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "timeline requires server-encrypted media")
		}
		chunk, err := db.First[model.Chunk](ctx, s.db, eq("record_key", chunkKey(row.Id, 0)))
		if err != nil {
			return nil, err
		}
		if chunk == nil {
			return nil, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "missing attachment data")
		}
		data, err := s.open(row, chunk)
		if err != nil {
			return nil, err
		}
		actual := http.DetectContentType(data)
		if actual != row.MediaType || !(strings.HasPrefix(actual, "image/") || strings.HasPrefix(actual, "video/")) {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "attachment type mismatch")
		}
	}
	return &pb.AssetResponse{Asset: assetView(row)}, nil
}

func chunkKey(asset string, index int64) string { return fmt.Sprintf("%s:%d", asset, index) }

func (s *Server) open(row *model.Asset, chunk *model.Chunk) ([]byte, error) {
	if pb.Mode(row.Mode) == pb.Mode_MODE_CLIENT_ENCRYPTED {
		return chunk.Data, nil
	}
	if s.cipher == nil || row.KeyId != s.keyID {
		return nil, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "storage key unavailable")
	}
	return s.cipher.Open(nil, nil, chunk.Data, []byte(chunk.Key))
}
