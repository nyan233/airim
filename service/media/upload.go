package media

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"mime"
	"strings"
	"time"
	"unicode/utf8"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/filetransfer"
	sp "github.com/nyan233/airim/infra/service/storage/client/pb"
	gp "github.com/nyan233/airim/service/group/client/pb"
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
	return s.reserve(ctx, id, req)
}
func (s *Server) reserve(ctx context.Context, user int64, r *pb.BeginUploadRequest) (*pb.UploadResponse, error) {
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
	if (purpose == "group_avatar") != (r.AvatarGroupId != "") {
		return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid avatar group")
	}
	switch purpose {
	case "group_avatar":
		if mediaType != "image/png" || r.Size > 5<<20 || r.Mode != pb.Mode_MODE_SERVER_ENCRYPTED || r.CoverFileId != "" {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "expected a square PNG")
		}
		a, err := s.groups.CheckAccess(ctx, &gp.AccessRequest{GroupId: r.AvatarGroupId, UserId: user})
		if err != nil {
			return nil, err
		}
		if !a.CanRead || a.Role < gp.Role_ROLE_ADMIN {
			return nil, reject(pb.ErrorCode_MEDIA_FORBIDDEN, "group administrator required")
		}
	case "file":
	case "profile_background":
		if mediaType != "image/png" || r.Size > 5<<20 {
			return nil, reject(pb.ErrorCode_MEDIA_INVALID_ARGUMENT, "invalid profile background")
		}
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
	row := &model.Asset{AvatarGroupId: r.AvatarGroupId, Id: "a_" + hex.EncodeToString(token[:]), OwnerId: user, RequestId: r.RequestId, Size: r.Size, MediaType: mediaType, Filename: r.Filename,
		Mode: int64(r.Mode), Purpose: purpose, State: "uploading", FileSha256: strings.ToLower(r.FileSha256), CoverFileId: r.CoverFileId, Duration: r.Duration}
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
			if current.AvatarGroupId != row.AvatarGroupId || current.Size != row.Size || current.MediaType != row.MediaType || current.Filename != row.Filename || current.Mode != row.Mode || current.Purpose != purpose || current.CoverFileId != row.CoverFileId || (row.FileSha256 != "" && row.FileSha256 != current.FileSha256) {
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
		_, e = s.db.Update(ctx, row, db.Set{"upload_id": row.UploadId, "upload_deadline": row.UploadDeadline, "next_check_at": time.Now().Unix()},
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
	if !row.Ready {
		out.ExpiresAt = grant.ExpiresAt
		for _, p := range grant.Parts {
			out.Parts = append(out.Parts, &pb.UploadPart{Number: p.Number, UploadUrl: p.UploadUrl, Etag: p.Etag, Size: p.Size, Uploaded: p.Uploaded})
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
	// Storage knows encrypted avatars. Media owns the more specific group binding.
	purpose := r.Purpose
	if purpose == "group_avatar" {
		purpose = "avatar"
	}
	return s.storage.ApplyUpload(ctx, &sp.ApplyUploadRequest{ApplyToken: s.applyToken, Scope: "im", Purpose: purpose, RequestId: r.Id, ExpectedBytes: expected(r), MediaType: "application/octet-stream"})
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
	row, e = s.verifyFile(ctx, row, 0, r.Etags...)
	if e != nil {
		return nil, e
	}
	return uploadView(row), nil
}
