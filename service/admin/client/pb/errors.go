package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *CallRelayResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *CallRelayResponse) SetStatus(s *Status) { r.Status = s }

func (r *CronJobResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *CronJobResponse) SetStatus(s *Status) { r.Status = s }

func (r *StorageResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *StorageResponse) SetStatus(s *Status) { r.Status = s }

func (r *ServiceConfigResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *ServiceConfigResponse) SetStatus(s *Status) { r.Status = s }

func (r *SessionResponse) RPCError() error              { return r.GetStatus().RPCError() }
func (r *SessionResponse) SetStatus(s *Status)          { r.Status = s }
func (r *EmptyResponse) RPCError() error                { return r.GetStatus().RPCError() }
func (r *EmptyResponse) SetStatus(s *Status)            { r.Status = s }
func (r *AccountResponse) RPCError() error              { return r.GetStatus().RPCError() }
func (r *AccountResponse) SetStatus(s *Status)          { r.Status = s }
func (r *AccountsResponse) RPCError() error             { return r.GetStatus().RPCError() }
func (r *AccountsResponse) SetStatus(s *Status)         { r.Status = s }
func (r *UserResponse) RPCError() error                 { return r.GetStatus().RPCError() }
func (r *UserResponse) SetStatus(s *Status)             { r.Status = s }
func (r *UsersResponse) RPCError() error                { return r.GetStatus().RPCError() }
func (r *UsersResponse) SetStatus(s *Status)            { r.Status = s }
func (r *PushTestDevicesResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *PushTestDevicesResponse) SetStatus(s *Status)  { r.Status = s }
func (r *PushTestResponse) RPCError() error             { return r.GetStatus().RPCError() }
func (r *PushTestResponse) SetStatus(s *Status)         { r.Status = s }
func (r *RoleResponse) RPCError() error                 { return r.GetStatus().RPCError() }
func (r *RoleResponse) SetStatus(s *Status)             { r.Status = s }
func (r *RolesResponse) RPCError() error                { return r.GetStatus().RPCError() }
func (r *RolesResponse) SetStatus(s *Status)            { r.Status = s }
func (r *AccountRoleResponse) RPCError() error          { return r.GetStatus().RPCError() }
func (r *AccountRoleResponse) SetStatus(s *Status)      { r.Status = s }
func (r *ServicesResponse) RPCError() error             { return r.GetStatus().RPCError() }
func (r *ServicesResponse) SetStatus(s *Status)         { r.Status = s }
func (r *NodesResponse) RPCError() error                { return r.GetStatus().RPCError() }
func (r *NodesResponse) SetStatus(s *Status)            { r.Status = s }
func (r *NodeMetricsResponse) RPCError() error          { return r.GetStatus().RPCError() }
func (r *NodeMetricsResponse) SetStatus(s *Status)      { r.Status = s }
func (r *MQResponse) RPCError() error                   { return r.GetStatus().RPCError() }
func (r *MQResponse) SetStatus(s *Status)               { r.Status = s }
func (r *MQTTDevicesResponse) RPCError() error          { return r.GetStatus().RPCError() }
func (r *MQTTDevicesResponse) SetStatus(s *Status)      { r.Status = s }
func (r *MQTTStatusResponse) RPCError() error           { return r.GetStatus().RPCError() }
func (r *MQTTStatusResponse) SetStatus(s *Status)       { r.Status = s }
func (r *PermissionStatusResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *PermissionStatusResponse) SetStatus(s *Status) { r.Status = s }
func (r *LogsResponse) RPCError() error                 { return r.GetStatus().RPCError() }
func (r *LogsResponse) SetStatus(s *Status)             { r.Status = s }
func (r *TraceResponse) RPCError() error                { return r.GetStatus().RPCError() }
func (r *TraceResponse) SetStatus(s *Status)            { r.Status = s }
func (r *QueryLogsResponse) RPCError() error            { return r.GetStatus().RPCError() }
func (r *QueryLogsResponse) SetStatus(s *Status)        { r.Status = s }

func (r *ListRequestTracesResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *ListRequestTracesResponse) SetStatus(s *Status) { r.Status = s }

func (r *InvitationCodesResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *InvitationCodesResponse) SetStatus(s *Status) { r.Status = s }
func (r *InvitationCodeResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *InvitationCodeResponse) SetStatus(s *Status)  { r.Status = s }

func (r *GatewayRoutesResponse) RPCError() error        { return r.GetStatus().RPCError() }
func (r *GatewayRoutesResponse) SetStatus(s *Status)    { r.Status = s }
func (r *GatewayRateLimitResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *GatewayRateLimitResponse) SetStatus(s *Status) { r.Status = s }

func (r *MerchantResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *MerchantResponse) SetStatus(s *Status) { r.Status = s }

func (r *BotDeliveriesResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BotDeliveriesResponse) SetStatus(s *Status) { r.Status = s }

func (r *ExecuteSQLResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *ExecuteSQLResponse) SetStatus(s *Status) { r.Status = s }
