package pb

import "github.com/nyan233/airim/infra/rpc"

func (r *ServiceConfigResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *ServiceConfigResponse) SetStatus(s *Status) { r.Status = s }

func statusError(s *Status) error {
	if s.GetCode() == ErrorCode_ADMIN_SUCCESS {
		return nil
	}
	return &rpc.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}
func (r *SessionResponse) RPCError() error              { return statusError(r.GetStatus()) }
func (r *SessionResponse) SetStatus(s *Status)          { r.Status = s }
func (r *EmptyResponse) RPCError() error                { return statusError(r.GetStatus()) }
func (r *EmptyResponse) SetStatus(s *Status)            { r.Status = s }
func (r *AccountResponse) RPCError() error              { return statusError(r.GetStatus()) }
func (r *AccountResponse) SetStatus(s *Status)          { r.Status = s }
func (r *AccountsResponse) RPCError() error             { return statusError(r.GetStatus()) }
func (r *AccountsResponse) SetStatus(s *Status)         { r.Status = s }
func (r *UserResponse) RPCError() error                 { return statusError(r.GetStatus()) }
func (r *UserResponse) SetStatus(s *Status)             { r.Status = s }
func (r *UsersResponse) RPCError() error                { return statusError(r.GetStatus()) }
func (r *UsersResponse) SetStatus(s *Status)            { r.Status = s }
func (r *RoleResponse) RPCError() error                 { return statusError(r.GetStatus()) }
func (r *RoleResponse) SetStatus(s *Status)             { r.Status = s }
func (r *RolesResponse) RPCError() error                { return statusError(r.GetStatus()) }
func (r *RolesResponse) SetStatus(s *Status)            { r.Status = s }
func (r *AccountRoleResponse) RPCError() error          { return statusError(r.GetStatus()) }
func (r *AccountRoleResponse) SetStatus(s *Status)      { r.Status = s }
func (r *ServicesResponse) RPCError() error             { return statusError(r.GetStatus()) }
func (r *ServicesResponse) SetStatus(s *Status)         { r.Status = s }
func (r *NodesResponse) RPCError() error                { return statusError(r.GetStatus()) }
func (r *NodesResponse) SetStatus(s *Status)            { r.Status = s }
func (r *NodeMetricsResponse) RPCError() error          { return statusError(r.GetStatus()) }
func (r *NodeMetricsResponse) SetStatus(s *Status)      { r.Status = s }
func (r *MQResponse) RPCError() error                   { return statusError(r.GetStatus()) }
func (r *MQResponse) SetStatus(s *Status)               { r.Status = s }
func (r *MQTTDevicesResponse) RPCError() error          { return statusError(r.GetStatus()) }
func (r *MQTTDevicesResponse) SetStatus(s *Status)      { r.Status = s }
func (r *MQTTStatusResponse) RPCError() error           { return statusError(r.GetStatus()) }
func (r *MQTTStatusResponse) SetStatus(s *Status)       { r.Status = s }
func (r *PermissionStatusResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *PermissionStatusResponse) SetStatus(s *Status) { r.Status = s }
func (r *LogsResponse) RPCError() error                 { return statusError(r.GetStatus()) }
func (r *LogsResponse) SetStatus(s *Status)             { r.Status = s }

func (r *InvitationCodesResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *InvitationCodesResponse) SetStatus(s *Status) { r.Status = s }
func (r *InvitationCodeResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *InvitationCodeResponse) SetStatus(s *Status)  { r.Status = s }

func (r *GatewayRoutesResponse) RPCError() error        { return statusError(r.GetStatus()) }
func (r *GatewayRoutesResponse) SetStatus(s *Status)    { r.Status = s }
func (r *GatewayRateLimitResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *GatewayRateLimitResponse) SetStatus(s *Status) { r.Status = s }

func (r *MerchantResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *MerchantResponse) SetStatus(s *Status) { r.Status = s }

func (r *BotDeliveriesResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *BotDeliveriesResponse) SetStatus(s *Status) { r.Status = s }
