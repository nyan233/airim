package media

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"mime"
	"strings"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
)

func uploadView(row *model.Asset) *pb.UploadResponse {
	return &pb.UploadResponse{Asset: assetView(row), NextChunk: row.NextChunk}
}

func (s *Server) BeginUpload(ctx context.Context, req *pb.BeginUploadRequest) (*pb.UploadResponse, error) {
	user, err := s.user(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	return s.beginUpload(ctx, user, req)
}
func (s *Server) beginUpload(ctx context.Context, user int64, req *pb.BeginUploadRequest) (*pb.UploadResponse, error) {
	mediaType, _, err := mime.ParseMediaType(req.GetMediaType())
	if err != nil || len(mediaType) > 128 || !strings.Contains(mediaType, "/") || strings.Contains(mediaType, "*") ||
		req.GetSize() <= 0 || req.GetSize() > maxSize || !uploadID.MatchString(req.GetRequestId()) ||
		len(req.GetFilename()) > 255 || !utf8.ValidString(req.GetFilename()) || strings.ContainsAny(req.GetFilename(), "\x00\r\n/\\") {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid upload metadata")
	}
	mode := req.GetMode()
	var keyID string
	switch mode {
	case pb.Mode_MODE_SERVER_ENCRYPTED:
		if s.cipher == nil {
			return nil, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "server encrypted storage key unavailable")
		}
		keyID = s.keyID
	case pb.Mode_MODE_CLIENT_ENCRYPTED:
		if mediaType != "application/octet-stream" || req.GetFilename() != "" {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "encrypted media requires opaque metadata")
		}
	default:
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid media mode")
	}
	var random [16]byte
	if _, err := rand.Read(random[:]); err != nil {
		return nil, err
	}
	row := &model.Asset{Id: "a_" + hex.EncodeToString(random[:]), OwnerId: user, RequestId: req.RequestId,
		Size: req.Size, MediaType: mediaType, Filename: req.Filename, Mode: int64(mode), KeyId: keyID}
	res := &pb.UploadResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		current, err := db.First[model.Asset](ctx, tx, eq("owner_id", user), eq("request_id", req.RequestId))
		if err != nil {
			return err
		}
		if current != nil {
			if current.Size != row.Size || current.MediaType != row.MediaType || current.Filename != row.Filename || current.Mode != row.Mode {
				return reject(pb.ErrorCode_MEDIA_CONFLICT, "request_id already used for different metadata")
			}
			res = uploadView(current)
			return nil
		}
		_, err = tx.Insert(ctx, row)
		res = uploadView(row)
		return err
	})
	return res, err
}

func (s *Server) updateUpload(ctx context.Context, user int64, id string, apply func(*db.Tx, *model.Asset) error) (*pb.UploadResponse, error) {
	res := &pb.UploadResponse{}
	err := s.db.Transact(ctx, false, func(tx *db.Tx) error {
		row, err := findAsset(ctx, tx, id)
		if err != nil {
			return err
		}
		if row.OwnerId != user {
			return reject(pb.ErrorCode_MEDIA_FORBIDDEN, "upload owner required")
		}
		if err := apply(tx, row); err != nil {
			return err
		}
		res = uploadView(row)
		return nil
	})
	return res, err
}

func (s *Server) UploadChunk(ctx context.Context, req *pb.UploadChunkRequest) (*pb.UploadResponse, error) {
	user, err := s.user(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	return s.uploadChunk(ctx, user, req)
}
func (s *Server) uploadChunk(ctx context.Context, user int64, req *pb.UploadChunkRequest) (*pb.UploadResponse, error) {
	index := req.GetIndex()
	data := req.GetData()
	if index < 0 || index >= maxSize/chunkSize+1 || len(data) == 0 || len(data) > chunkSize {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid chunk")
	}
	return s.updateUpload(ctx, user, req.GetResourceId(), func(tx *db.Tx, row *model.Asset) error {
		if expected := min(int64(chunkSize), row.Size-index*chunkSize); int64(len(data)) != expected {
			return reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "chunk size differs from declared upload")
		}
		id := chunkKey(row.Id, index)
		if index < row.NextChunk {
			old, err := db.First[model.Chunk](ctx, tx, eq("record_key", id))
			if err != nil {
				return err
			}
			if old == nil {
				return fmt.Errorf("missing media chunk %s", id)
			}
			previous, err := s.open(row, old)
			if err != nil {
				return err
			}
			if !bytes.Equal(data, previous) {
				return reject(pb.ErrorCode_MEDIA_CONFLICT, "chunk differs from previous upload")
			}
			return nil
		}
		if index != row.NextChunk || row.Ready {
			return reject(pb.ErrorCode_MEDIA_CONFLICT, "upload requires next chunk in order")
		}
		var stored []byte
		if pb.Mode(row.Mode) == pb.Mode_MODE_SERVER_ENCRYPTED {
			if s.cipher == nil || row.KeyId != s.keyID {
				return reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "storage key unavailable")
			}
			stored = s.cipher.Seal(nil, nil, data, []byte(id))
		} else {
			stored = data
		}
		if _, err := tx.Insert(ctx, &model.Chunk{Key: id, Data: stored}); err != nil {
			return err
		}
		row.NextChunk++
		_, err := tx.Update(ctx, row, db.Set{"next_chunk": row.NextChunk}, eq("id", row.Id))
		return err
	})
}

func (s *Server) CompleteUpload(ctx context.Context, req *pb.CompleteUploadRequest) (*pb.UploadResponse, error) {
	user, err := s.user(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	return s.completeUpload(ctx, user, req)
}
func (s *Server) completeUpload(ctx context.Context, user int64, req *pb.CompleteUploadRequest) (*pb.UploadResponse, error) {
	return s.updateUpload(ctx, user, req.GetResourceId(), func(tx *db.Tx, row *model.Asset) error {
		if row.Ready {
			return nil
		}
		if row.NextChunk != (row.Size+chunkSize-1)/chunkSize {
			return reject(pb.ErrorCode_MEDIA_CONFLICT, "upload is incomplete")
		}
		row.Ready = true
		_, err := tx.Update(ctx, row, db.Set{"ready": true}, eq("id", row.Id))
		return err
	})
}
