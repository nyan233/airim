package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *AdminUserResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *AdminUserResponse) SetStatus(s *Status)  { r.Status = s }
func (r *AdminUsersResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *AdminUsersResponse) SetStatus(s *Status) { r.Status = s }

func (r *ActiveSessionDevicesResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *ActiveSessionDevicesResponse) SetStatus(s *Status) { r.Status = s }

func (r *InspectSessionResponse) RPCError() error        { return r.GetStatus().RPCError() }
func (r *InspectSessionResponse) SetStatus(s *Status)    { r.Status = s }
func (r *AuthResponse) RPCError() error                  { return r.GetStatus().RPCError() }
func (r *AuthResponse) SetStatus(s *Status)              { r.Status = s }
func (r *ChatDefaultsResponse) RPCError() error          { return r.GetStatus().RPCError() }
func (r *ChatDefaultsResponse) SetStatus(s *Status)      { r.Status = s }
func (r *PreferencesResponse) RPCError() error           { return r.GetStatus().RPCError() }
func (r *PreferencesResponse) SetStatus(s *Status)       { r.Status = s }
func (r *ChatPolicyResponse) RPCError() error            { return r.GetStatus().RPCError() }
func (r *ChatPolicyResponse) SetStatus(s *Status)        { r.Status = s }
func (r *LogoutResponse) RPCError() error                { return r.GetStatus().RPCError() }
func (r *LogoutResponse) SetStatus(s *Status)            { r.Status = s }
func (r *ProfileResponse) RPCError() error               { return r.GetStatus().RPCError() }
func (r *ProfileResponse) SetStatus(s *Status)           { r.Status = s }
func (r *MyProfileResponse) RPCError() error             { return r.GetStatus().RPCError() }
func (r *MyProfileResponse) SetStatus(s *Status)         { r.Status = s }
func (r *ApplyAvatarUploadResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *ApplyAvatarUploadResponse) SetStatus(s *Status) { r.Status = s }

func (r *BlockedUsersResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BlockedUsersResponse) SetStatus(s *Status) { r.Status = s }

func (r *InvitationCodesResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *InvitationCodesResponse) SetStatus(s *Status) { r.Status = s }
func (r *InvitationCodeResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *InvitationCodeResponse) SetStatus(s *Status)  { r.Status = s }

func (r *SearchProfilesResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *SearchProfilesResponse) SetStatus(s *Status) { r.Status = s }

func (r *ContactQRResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *ContactQRResponse) SetStatus(s *Status) { r.Status = s }

func (r *AllowedPeersResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *AllowedPeersResponse) SetStatus(s *Status) { r.Status = s }

func (r *PushEndpointResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *PushEndpointResponse) SetStatus(s *Status) { r.Status = s }
func (r *PushTargetsResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *PushTargetsResponse) SetStatus(s *Status)  { r.Status = s }
func (r *ResolvedPushEndpoint) RPCError() error     { return r.GetStatus().RPCError() }
func (r *ResolvedPushEndpoint) SetStatus(s *Status) { r.Status = s }

func (r *BatchProfilesResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BatchProfilesResponse) SetStatus(s *Status) { r.Status = s }
