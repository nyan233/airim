package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func statusError(s *Status) error {
	if s.GetCode() == ErrorCode_BOT_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}

func (r *AdminResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *AdminResponse) SetStatus(s *Status) { r.Status = s }

func (r *CredentialResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *CredentialResponse) SetStatus(s *Status) { r.Status = s }

func (r *BotResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *BotResponse) SetStatus(s *Status) { r.Status = s }

func (r *BotsResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *BotsResponse) SetStatus(s *Status) { r.Status = s }

func (r *InvitationResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *InvitationResponse) SetStatus(s *Status) { r.Status = s }

func (r *InstallationResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *InstallationResponse) SetStatus(s *Status) { r.Status = s }

func (r *InstallationsResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *InstallationsResponse) SetStatus(s *Status) { r.Status = s }

func (r *SentResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *SentResponse) SetStatus(s *Status) { r.Status = s }

func (r *MenuResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *MenuResponse) SetStatus(s *Status) { r.Status = s }

func (r *InteractionResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *InteractionResponse) SetStatus(s *Status) { r.Status = s }

func (r *DeliveriesResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *DeliveriesResponse) SetStatus(s *Status) { r.Status = s }

func (r *UploadResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *UploadResponse) SetStatus(s *Status) { r.Status = s }
