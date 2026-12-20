package media

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"mime"
	"strings"
	"time"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/filetransfer"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/media/client/model"
	"github.com/nyan233/airim/service/media/client/pb"
)

func uploadView(r *model.Asset) *pb.UploadResponse {
	return &pb.UploadResponse{Asset: assetView(r), NextChunk: r.NextChunk, UploadId: r.UploadId, UploadDeadline: r.UploadDeadline}
}
func (s *Server) PreUpload(ctx context.Context, req *pb.BeginUploadRequest) (*pb.UploadResponse, error) {
	id, e := s.user(ctx, req.GetSessionToken())
	if e != nil {
		return nil, e
	}
	return s.reserve(ctx, id, req, true)
}
func (s *Server) BeginUpload(ctx context.Context, req *pb.BeginUploadRequest) (*pb.UploadResponse, error) {
	id, e := s.user(ctx, req.GetSessionToken())
	if e != nil {
		return nil, e
	}
	return s.beginUpload(ctx, id, req)
}
func (s *Server) beginUpload(ctx context.Context, id int64, r *pb.BeginUploadRequest) (*pb.UploadResponse, error) {
	return s.reserve(ctx, id, r, false)
}

func (s *Server) reserve(ctx context.Context, user int64, r *pb.BeginUploadRequest, direct bool) (*pb.UploadResponse, error) {
	mediaType, _, err := mime.ParseMediaType(r.GetMediaType())
	if err != nil || len(mediaType) > 128 || !strings.Contains(mediaType, "/") || strings.Contains(mediaType, "*") ||
		r.GetSize() <= 0 || r.GetSize() > maxSize || !uploadID.MatchString(r.GetRequestId()) || r.GetDuration() < 0 ||
		len(r.GetFilename()) > 255 || !utf8.ValidString(r.GetFilename()) || strings.ContainsAny(r.GetFilename(), "\x00\r\n/\\") {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid upload metadata")
	}
	if s.cipher == nil || s.applyToken == "" {
		return nil, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "media storage unavailable")
	}
	purpose := r.Purpose
	if purpose == "" {
		purpose = "file"
	}
	switch purpose {
	case "file":
	case "avatar", "cover":
		if !strings.HasPrefix(mediaType, "image/") || r.Size > 5<<20 {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid image")
		}
	default:
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid purpose")
	}
	if r.FileSha256 != "" {
		b, e := hex.DecodeString(r.FileSha256)
		if e != nil || len(b) != 32 {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid file digest")
		}
	}
	var token [16]byte
	rand.Read(token[:])
	row := &model.Asset{Id: "a_" + hex.EncodeToString(token[:]), OwnerId: user, RequestId: r.RequestId, Size: r.Size, MediaType: mediaType, Filename: r.Filename,
		Mode: int64(r.Mode), Purpose: purpose, State: "uploading", Direct: direct, FileSha256: strings.ToLower(r.FileSha256), CoverFileId: r.CoverFileId, Duration: r.Duration}
	switch r.Mode {
	case pb.Mode_MODE_SERVER_ENCRYPTED:
		k := filetransfer.NewKey()
		row.SealedKey = filetransfer.Seal(s.cipher, "media/"+row.Id, append(append(k.Key, k.Prefix...), k.Context...))
		row.KeyId = "k1"
	case pb.Mode_MODE_CLIENT_ENCRYPTED:
		if mediaType != "application/octet-stream" || r.Filename != "" || purpose != "file" || r.CoverFileId != "" || r.Duration != 0 {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "opaque metadata required")
		}
	default:
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid media mode")
	}
	if r.CoverFileId != "" {
		c, e := findAsset(ctx, s.db, r.CoverFileId)
		if e != nil {
			return nil, e
		}
		if !c.Ready || c.Purpose != "cover" || c.OwnerId != user || !strings.HasPrefix(mediaType, "video/") {
			return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "invalid cover")
		}
		row.ThumbnailUrl = c.ThumbnailUrl
	}
	var reserved *model.Asset
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		current, e := db.First[model.Asset](ctx, tx, eq("owner_id", user), eq("request_id", r.RequestId))
		if e != nil {
			return e
		}
		if current != nil {
			if current.Size != row.Size || current.MediaType != row.MediaType || current.Filename != row.Filename || current.Mode != row.Mode || current.Direct != row.Direct || current.Purpose != purpose || current.CoverFileId != row.CoverFileId || (row.FileSha256 != "" && row.FileSha256 != current.FileSha256) {
				return reject(pb.ErrorCode_MEDIA_CONFLICT, "request_id reused with different metadata")
			}
			reserved = current
			return nil
		}
		reserved = row
		_, e = tx.Insert(ctx, row)
		return e
	})
	if err != nil {
		return nil, err
	}
	row = reserved
	if row.Ready {
		return uploadView(row), nil
	}
	if e := terminal(row); e != nil {
		return nil, e
	}
	grant, e := s.apply(ctx, row)
	if e != nil {
		return nil, e
	}
	if row.UploadId == "" {
		row.UploadId = grant.UploadId
		row.UploadDeadline = grant.UploadDeadline
		_, e = s.db.Update(ctx, row, db.Set{"upload_id": row.UploadId, "upload_deadline": row.UploadDeadline, "next_check_at": time.Now().Add(6 * time.Hour).Unix()},
			eq("id", row.Id), eq("owner_id", user), eq("upload_id", ""))
		if e != nil {
			return nil, e
		}
	}
	if grant.UploadId != row.UploadId {
		return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "upload changed")
	}
	if grant.State == "confirmed" || grant.State == "assembling" {
		row, e = s.verify(ctx, row)
		if e != nil {
			return nil, e
		}
	}
	out := uploadView(row)
	if direct && !row.Ready {
		out.ExpiresAt = grant.ExpiresAt
		for _, p := range grant.Parts {
			out.Parts = append(out.Parts, &pb.UploadPart{Number: p.Number, UploadUrl: p.UploadUrl, Authorization: p.Authorization, Size: p.Size, Uploaded: p.Uploaded})
		}
		if row.SealedKey != "" {
			k, e := s.key(row)
			if e != nil {
				return nil, e
			}
			out.AesKey = k.Key
			out.Encryption = params(k)
		}
	}
	return out, nil
}
func params(k filetransfer.Key) *pb.Encryption {
	return &pb.Encryption{Version: 1, NoncePrefix: k.Prefix, ContextId: k.Context, PlaintextChunkSize: filetransfer.PlainChunk}
}
func (s *Server) key(r *model.Asset) (filetransfer.Key, error) {
	if s.cipher != nil && r.KeyId == "k1" {
		b, e := filetransfer.Open(s.cipher, "media/"+r.Id, r.SealedKey)
		if e == nil && len(b) == 56 {
			return filetransfer.Key{Key: b[:32:32], Prefix: b[32:40:40], Context: b[40:]}, nil
		}
	}
	return filetransfer.Key{}, reject(pb.ErrorCode_MEDIA_UNAVAILABLE, "media key unavailable")
}
func expected(r *model.Asset) int64 {
	if r.Mode == int64(pb.Mode_MODE_SERVER_ENCRYPTED) {
		return filetransfer.CipherSize(r.Size)
	}
	return r.Size
}
func (s *Server) apply(ctx context.Context, r *model.Asset) (*sp.ApplyUploadResponse, error) {
	return s.storage.ApplyUpload(ctx, &sp.ApplyUploadRequest{ApplyToken: s.applyToken, Scope: "im", Purpose: r.Purpose, RequestId: r.Id, ExpectedBytes: expected(r), MediaType: "application/octet-stream", SmallParts: !r.Direct})
}
func (s *Server) UploadChunk(ctx context.Context, r *pb.UploadChunkRequest) (*pb.UploadResponse, error) {
	id, e := s.user(ctx, r.GetSessionToken())
	if e != nil {
		return nil, e
	}
	return s.uploadChunk(ctx, id, r)
}
func (s *Server) owned(ctx context.Context, user int64, id string) (*model.Asset, error) {
	row, e := findAsset(ctx, s.db, id)
	if e != nil {
		return nil, e
	}
	if user != row.OwnerId {
		return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "upload owner required")
	}
	return row, terminal(row)
}
func (s *Server) uploadChunk(ctx context.Context, user int64, r *pb.UploadChunkRequest) (*pb.UploadResponse, error) {
	row, e := s.owned(ctx, user, r.GetResourceId())
	if e != nil {
		return nil, e
	}
	i := r.Index
	unit := assetView(row).ChunkSize
	if row.Direct || i < 0 || i > row.NextChunk || i > maxSize/unit || len(r.Data) == 0 || int64(len(r.Data)) != min(unit, row.Size-i*unit) {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid chunk")
	}
	if !row.Ready && time.Now().Unix() >= row.UploadDeadline && row.NextChunk*unit < row.Size {
		return nil, reject(pb.ErrorCode_MEDIA_EXPIRED, "upload expired")
	}
	// Bind each nonce to exactly one plaintext across retries and replicas.
	hash := fmt.Sprintf("%x", sha256.Sum256(r.Data))
	_, e = s.db.Raw(ctx, "INSERT INTO media_part_hashes(file_id,part,digest) VALUES(?,?,?) ON CONFLICT DO NOTHING", row.Id, i, hash)
	if e != nil {
		return nil, e
	}
	result, e := s.db.QueryRaw(ctx, "SELECT digest FROM media_part_hashes WHERE file_id=? AND part=?", row.Id, i)
	if e != nil {
		return nil, e
	}
	if len(result.Rows) != 1 || result.Rows[0].Values[0].GetTextValue() != hash {
		return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "chunk differs from previous upload")
	}
	if i < row.NextChunk || row.Ready {
		return uploadView(row), nil
	}
	grant, e := s.apply(ctx, row)
	if e != nil {
		return nil, e
	}
	if grant.UploadId != row.UploadId {
		return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "upload changed")
	}
	if grant.State == "uploading" {
		if i >= int64(len(grant.Parts)) {
			return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "upload pending")
		}
		p := grant.Parts[i]
		if !p.Uploaded {
			data := r.Data
			if row.SealedKey != "" {
				k, e := s.key(row)
				if e != nil {
					return nil, e
				}
				data, e = k.Transform(row.Size, uint32(i), data, false)
				if e != nil {
					return nil, e
				}
			}
			if e = putPart(ctx, p, data); e != nil {
				return nil, e
			}
		}
	}
	_, e = s.db.Update(ctx, row, db.Set{"next_chunk": i + 1}, eq("id", row.Id), eq("owner_id", user), eq("ready", false), eq("next_chunk", i))
	if e != nil {
		return nil, e
	}
	row.NextChunk = i + 1
	return uploadView(row), nil
}
func (s *Server) CompleteUpload(ctx context.Context, r *pb.CompleteUploadRequest) (*pb.UploadResponse, error) {
	user, e := s.user(ctx, r.GetSessionToken())
	if e != nil {
		return nil, e
	}
	return s.completeUpload(ctx, user, r)
}
func (s *Server) completeUpload(ctx context.Context, user int64, r *pb.CompleteUploadRequest) (*pb.UploadResponse, error) {
	row, e := s.owned(ctx, user, r.GetResourceId())
	if e != nil {
		return nil, e
	}
	if r.UploadId != "" && r.UploadId != row.UploadId {
		return nil, reject(pb.ErrorCode_MEDIA_CONFLICT, "upload id mismatch")
	}
	row, e = s.verify(ctx, row)
	if e != nil {
		return nil, e
	}
	return uploadView(row), nil
}
