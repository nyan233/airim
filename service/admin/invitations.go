package admin

import (
	"context"
	"crypto/sha256"
	"encoding/hex"

	"github.com/nyan233/airim/service/admin/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

const (
	invitationsRead  = "admin.invitations.read"
	invitationsWrite = "admin.invitations.write"
)

func (s *Server) GenerateInvitationCodes(ctx context.Context, req *pb.GenerateInvitationCodesRequest) (*pb.InvitationCodesResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), invitationsWrite)
	if err != nil {
		return nil, err
	}
	if !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "reason required")
	}
	out, err := s.users.AdminGenerateInvitationCodes(ctx, &userpb.AdminGenerateInvitationCodesRequest{
		Count: req.GetCount(), CreatedByAdminId: actor.Id,
	})
	if err != nil {
		return nil, err
	}
	audit(ctx, actor.Id, "generate_invitation_codes", len(out.GetInvitations()), req.GetReason())
	return &pb.InvitationCodesResponse{Invitations: out.GetInvitations()}, nil
}

func (s *Server) ListInvitationCodes(ctx context.Context, req *pb.ListInvitationCodesRequest) (*pb.InvitationCodesResponse, error) {
	if _, err := s.authorize(ctx, req.GetSessionToken(), invitationsRead); err != nil {
		return nil, err
	}
	out, err := s.users.AdminListInvitationCodes(ctx, &userpb.AdminListInvitationCodesRequest{
		AfterCode: req.GetAfterCode(), Limit: req.GetLimit(), State: req.GetState(), Code: req.GetCode(),
	})
	if err != nil {
		return nil, err
	}
	return &pb.InvitationCodesResponse{Invitations: out.GetInvitations(), NextAfterCode: out.GetNextAfterCode()}, nil
}

func (s *Server) DisableInvitationCode(ctx context.Context, req *pb.DisableInvitationCodeRequest) (*pb.InvitationCodeResponse, error) {
	actor, err := s.authorize(ctx, req.GetSessionToken(), invitationsWrite)
	if err != nil {
		return nil, err
	}
	if !validReason(req.GetReason()) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "reason required")
	}
	out, err := s.users.AdminDisableInvitationCode(ctx, &userpb.AdminDisableInvitationCodeRequest{Code: req.GetCode()})
	if err != nil {
		return nil, err
	}
	invitation := out.GetInvitation()
	digest := sha256.Sum256([]byte(invitation.GetCode()))
	audit(ctx, actor.Id, "disable_invitation_code", hex.EncodeToString(digest[:]), req.GetReason())
	return &pb.InvitationCodeResponse{Invitation: invitation}, nil
}
