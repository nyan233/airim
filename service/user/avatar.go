package user

import (
	"context"
	"crypto/rand"
	"fmt"
	"strings"

	database "github.com/nyan233/airim/infra/database"
	mp "github.com/nyan233/airim/service/media/client/pb"
	"github.com/nyan233/airim/service/user/client/pb"
)

func (s *Server) ApplyAvatarUpload(ctx context.Context, req *pb.ApplyAvatarUploadRequest) (*pb.ApplyAvatarUploadResponse, error) {
	if _, err := s.sessionUser(ctx, req.GetSessionToken()); err != nil {
		return nil, err
	}
	if req.GetSize() <= 0 || req.GetSize() > s.config.maxAvatarBytes {
		return nil, fmt.Errorf("%w: avatar size must be between 1 and %d bytes", ErrInvalidArgument, s.config.maxAvatarBytes)
	}
	mediaType := strings.ToLower(strings.TrimSpace(req.GetMediaType()))
	if !strings.HasPrefix(mediaType, "image/") || len(mediaType) > 100 {
		return nil, fmt.Errorf("%w: avatar media type must be an image MIME type", ErrInvalidArgument)
	}
	id := req.RequestId
	if id == "" {
		id = rand.Text()
	}
	if s.uploader == nil {
		return nil, fmt.Errorf("media unavailable")
	}
	grant, err := s.uploader.PreUpload(ctx, &mp.BeginUploadRequest{SessionToken: req.GetSessionToken(), RequestId: id, Purpose: "avatar", Size: req.Size, Mode: mp.Mode_MODE_SERVER_ENCRYPTED, MediaType: mediaType})
	if err != nil {
		return nil, err
	}
	out := &pb.ApplyAvatarUploadResponse{AvatarFileId: grant.GetAsset().GetResourceId(), UploadId: grant.UploadId, UploadDeadline: grant.UploadDeadline}
	if grant.GetAsset().GetReady() {
		return out, nil
	}
	if len(grant.Parts) != 1 || grant.Encryption == nil {
		return nil, fmt.Errorf("invalid avatar grant")
	}
	out.UploadUrl = grant.Parts[0].UploadUrl
	out.Authorization = grant.Parts[0].Authorization
	out.ExpiresAt = grant.ExpiresAt
	out.AesKey = grant.AesKey
	out.NoncePrefix = grant.Encryption.NoncePrefix
	out.ContextId = grant.Encryption.ContextId
	out.PlaintextChunkSize = grant.Encryption.PlaintextChunkSize
	return out, nil
}

// Profiles expose a public preview. The original stays private in media.
func (s *Server) SetAvatar(ctx context.Context, req *pb.SetAvatarRequest) (*pb.ProfileResponse, error) {
	user, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if req.AvatarUrl != "" {
		return nil, fmt.Errorf("%w: avatar_file_id required", ErrInvalidArgument)
	}
	var avatarURL string
	if req.AvatarFileId != "" {
		a, err := s.uploader.CheckAttachment(ctx, &mp.CheckAttachmentRequest{UserId: user.Id, ResourceId: req.AvatarFileId})
		if err != nil {
			return nil, err
		}
		if !a.GetAsset().GetReady() || a.Asset.Purpose != "avatar" || a.Asset.ResourceId != req.AvatarFileId || a.Asset.ThumbnailUrl == "" {
			return nil, ErrInvalidArgument
		}
		avatarURL = a.Asset.ThumbnailUrl
	}
	if err := s.store.UpdateUser(ctx, user.Id, database.Set{
		"avatar_url": avatarURL, "avatar_file_id": req.AvatarFileId,
		"updated_at": s.now().Unix(),
	}); err != nil {
		return nil, fmt.Errorf("update avatar: %w", err)
	}
	updated, err := s.store.UserByID(ctx, user.Id)
	if err != nil {
		return nil, fmt.Errorf("reload profile: %w", err)
	}
	return &pb.ProfileResponse{Profile: s.toProfile(updated)}, nil
}
