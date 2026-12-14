package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func (r *AdminUserResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *AdminUserResponse) SetStatus(s *Status)  { r.Status = s }
func (r *AdminUsersResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *AdminUsersResponse) SetStatus(s *Status) { r.Status = s }

func (r *ActiveSessionDevicesResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *ActiveSessionDevicesResponse) SetStatus(s *Status) { r.Status = s }

func statusError(s *Status) error {
	if s.GetCode() == ErrorCode_USER_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}

func (r *InspectSessionResponse) RPCError() error        { return statusError(r.GetStatus()) }
func (r *InspectSessionResponse) SetStatus(s *Status)    { r.Status = s }
func (r *AuthResponse) RPCError() error                  { return statusError(r.GetStatus()) }
func (r *AuthResponse) SetStatus(s *Status)              { r.Status = s }
func (r *PreferencesResponse) RPCError() error           { return statusError(r.GetStatus()) }
func (r *PreferencesResponse) SetStatus(s *Status)       { r.Status = s }
func (r *ChatPolicyResponse) RPCError() error            { return statusError(r.GetStatus()) }
func (r *ChatPolicyResponse) SetStatus(s *Status)        { r.Status = s }
func (r *LogoutResponse) RPCError() error                { return statusError(r.GetStatus()) }
func (r *LogoutResponse) SetStatus(s *Status)            { r.Status = s }
func (r *ProfileResponse) RPCError() error               { return statusError(r.GetStatus()) }
func (r *ProfileResponse) SetStatus(s *Status)           { r.Status = s }
func (r *MyProfileResponse) RPCError() error             { return statusError(r.GetStatus()) }
func (r *MyProfileResponse) SetStatus(s *Status)         { r.Status = s }
func (r *ApplyAvatarUploadResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *ApplyAvatarUploadResponse) SetStatus(s *Status) { r.Status = s }

func (r *BlockedUsersResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *BlockedUsersResponse) SetStatus(s *Status) { r.Status = s }

func (r *InvitationCodesResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *InvitationCodesResponse) SetStatus(s *Status) { r.Status = s }
func (r *InvitationCodeResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *InvitationCodeResponse) SetStatus(s *Status)  { r.Status = s }

func (r *SearchProfilesResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *SearchProfilesResponse) SetStatus(s *Status) { r.Status = s }

func (r *ContactQRResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *ContactQRResponse) SetStatus(s *Status) { r.Status = s }

func (r *AllowedPeersResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *AllowedPeersResponse) SetStatus(s *Status) { r.Status = s }
