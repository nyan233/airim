package user

import (
	"context"
	"errors"
	"fmt"

	database "github.com/nyan233/airim/infra/database"
	mp "github.com/nyan233/airim/service/media/client/pb"
	"github.com/nyan233/airim/service/user/client/pb"
)

// GetProfile returns the public profile of a user.
func (s *Server) GetProfile(ctx context.Context, req *pb.GetProfileRequest) (*pb.ProfileResponse, error) {
	if req.GetUserId() <= 0 {
		return nil, fmt.Errorf("%w: user id must be positive", ErrInvalidArgument)
	}
	user, err := s.store.UserByID(ctx, req.GetUserId())
	if errors.Is(err, ErrNotFound) {
		return nil, err
	}
	if err != nil {
		return nil, fmt.Errorf("look up profile: %w", err)
	}
	return &pb.ProfileResponse{Profile: s.toProfile(user)}, nil
}

// GetMyProfile returns the caller's profile together with the account name.
func (s *Server) GetMyProfile(ctx context.Context, req *pb.GetMyProfileRequest) (*pb.MyProfileResponse, error) {
	user, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	return &pb.MyProfileResponse{Account: user.Account, Profile: s.toProfile(user)}, nil
}

// UpdateProfile applies only the fields present in the request.
func (s *Server) UpdateProfile(ctx context.Context, req *pb.UpdateProfileRequest) (*pb.ProfileResponse, error) {
	user, err := s.sessionUser(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	set := make(database.Set, 5)
	if req.Name != nil {
		name, err := checkName(req.GetName())
		if err != nil {
			return nil, err
		}
		set["name"] = name
	}
	if req.Gender != nil {
		gender, err := normalizeGender(req.GetGender())
		if err != nil {
			return nil, err
		}
		set["gender"] = gender
	}
	if req.Signature != nil {
		signature, err := normalizeSignature(req.GetSignature())
		if err != nil {
			return nil, err
		}
		set["signature"] = signature
	}
	if req.Mood != nil {
		mood, err := normalizeMood(req.GetMood())
		if err != nil {
			return nil, err
		}
		set["mood"] = mood
	}
	if bg := req.Background; bg != nil {
		url, err := s.backgroundPreview(ctx, user.Id, bg)
		if err != nil {
			return nil, err
		}
		set["background_palette"], set["background_pattern"] = bg.Palette, bg.Pattern
		set["background_file_id"], set["background_url"] = bg.FileId, url
		set["background_updated_at"] = s.now().UnixMicro()
	}
	if len(set) == 0 {
		return &pb.ProfileResponse{Profile: s.toProfile(user)}, nil
	}
	set["updated_at"] = s.now().Unix()
	if err := s.store.UpdateUser(ctx, user.Id, set); err != nil {
		return nil, fmt.Errorf("update profile: %w", err)
	}
	updated, err := s.store.UserByID(ctx, user.Id)
	if err != nil {
		return nil, fmt.Errorf("reload profile: %w", err)
	}
	return &pb.ProfileResponse{Profile: s.toProfile(updated)}, nil
}

// A profile may reference one preset or a verified public rendition of
// the caller's crop. Never accept a URL from an update request.
func (s *Server) backgroundPreview(ctx context.Context, owner int64, bg *pb.ProfileBackground) (string, error) {
	if bg.PreviewUrl != "" {
		return "", ErrInvalidArgument
	}
	switch bg.Palette {
	case "default":
		if bg.FileId == "" && bg.Pattern == "" {
			return "", nil
		}
	case "mint", "blue", "sunset", "violet":
		if bg.FileId == "" && (bg.Pattern == "" || bg.Pattern == "bubbles" || bg.Pattern == "stars") {
			return "", nil
		}
	case "":
		if bg.FileId == "" || bg.Pattern != "" {
			return "", ErrInvalidArgument
		}
		if s.uploader == nil {
			return "", errors.New("media unavailable")
		}
		res, err := s.uploader.CheckAttachment(ctx, &mp.CheckAttachmentRequest{UserId: owner, ResourceId: bg.FileId})
		if err != nil {
			return "", err
		}
		a := res.GetAsset()
		if a.GetReady() && a.ResourceId == bg.FileId && a.Purpose == "profile_background" && a.ThumbnailUrl != "" {
			return a.ThumbnailUrl, nil
		}
	}
	return "", ErrInvalidArgument
}
