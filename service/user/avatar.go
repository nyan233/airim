package user

import (
	"context"
	"fmt"
	"net/url"
	"strings"

	database "github.com/nyan233/airim/infra/service/database/client"
	storagepb "github.com/nyan233/airim/infra/service/storage/client/pb"
	"github.com/nyan233/airim/service/user/client/pb"
)

// ApplyAvatarUpload requests a short-lived upload channel from storage on
// behalf of an authenticated user. The user service owns the privileged
// storage apply token; clients never see it.
func (s *Server) ApplyAvatarUpload(ctx context.Context, req *pb.ApplyAvatarUploadRequest) (*pb.ApplyAvatarUploadResponse, error) {
	if _, err := s.sessionUser(ctx, req.GetSessionToken()); err != nil {
		return nil, err
	}
	if s.config.storageApplyToken == "" {
		return nil, fmt.Errorf("avatar uploads are disabled: AIRIM_STORAGE_APPLY_TOKEN is empty")
	}
	if req.GetSize() <= 0 || req.GetSize() > s.config.maxAvatarBytes {
		return nil, fmt.Errorf("%w: avatar size must be between 1 and %d bytes", ErrInvalidArgument, s.config.maxAvatarBytes)
	}
	mediaType := strings.ToLower(strings.TrimSpace(req.GetMediaType()))
	if !strings.HasPrefix(mediaType, "image/") || len(mediaType) > 100 {
		return nil, fmt.Errorf("%w: avatar media type must be an image MIME type", ErrInvalidArgument)
	}
	response, err := s.uploader.ApplyUpload(ctx, &storagepb.ApplyUploadRequest{
		Size:       req.GetSize(),
		MediaType:  mediaType,
		ApplyToken: s.config.storageApplyToken,
	})
	if err != nil {
		return nil, fmt.Errorf("apply avatar upload: %w", err)
	}
	return &pb.ApplyAvatarUploadResponse{
		UploadUrl: response.GetUploadUrl(),
		ExpiresAt: response.GetExpiresAt(),
	}, nil
}

// SetAvatar stores an uploaded storage resource URL as the user's avatar. An
// empty URL clears the avatar. Only URLs under the configured storage public
// base are accepted, so clients cannot point the profile at arbitrary hosts.
func (s *Server) SetAvatar(ctx context.Context, req *pb.SetAvatarRequest) (*pb.ProfileResponse, error) {
	user, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	avatarURL := strings.TrimSpace(req.GetAvatarUrl())
	if err := s.validateAvatarURL(avatarURL); err != nil {
		return nil, err
	}
	if err := s.store.UpdateUser(ctx, user.Id, database.Set{
		"avatar_url": avatarURL,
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

func (s *Server) validateAvatarURL(raw string) error {
	if raw == "" {
		return nil
	}
	if len(raw) > maxAvatarURLBytes {
		return fmt.Errorf("%w: avatar URL is too long", ErrInvalidArgument)
	}
	parsed, err := url.Parse(raw)
	if err != nil || parsed.Scheme == "" || parsed.Host == "" ||
		parsed.User != nil || parsed.RawQuery != "" || parsed.Fragment != "" {
		return fmt.Errorf("%w: avatar URL must be a storage resource URL", ErrInvalidArgument)
	}
	base := s.config.avatarBase
	if parsed.Scheme != base.Scheme || parsed.Host != base.Host {
		return fmt.Errorf("%w: avatar URL must point to the configured storage", ErrInvalidArgument)
	}
	prefix := trimTrailingSlash(base.Path) + "/objects/"
	if !strings.HasPrefix(parsed.Path, prefix) || len(parsed.Path) == len(prefix) {
		return fmt.Errorf("%w: avatar URL must be a storage object URL", ErrInvalidArgument)
	}
	return nil
}
