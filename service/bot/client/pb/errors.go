package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *PublishMessageResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *PublishMessageResponse) SetStatus(s *Status) { r.Status = s }

func (r *AdminResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *AdminResponse) SetStatus(s *Status) { r.Status = s }

func (r *CredentialResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *CredentialResponse) SetStatus(s *Status) { r.Status = s }

func (r *BotResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BotResponse) SetStatus(s *Status) { r.Status = s }

func (r *BotsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BotsResponse) SetStatus(s *Status) { r.Status = s }

func (r *InvitationResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *InvitationResponse) SetStatus(s *Status) { r.Status = s }

func (r *InstallationResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *InstallationResponse) SetStatus(s *Status) { r.Status = s }

func (r *InstallationsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *InstallationsResponse) SetStatus(s *Status) { r.Status = s }

func (r *SentResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *SentResponse) SetStatus(s *Status) { r.Status = s }

func (r *MenuResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *MenuResponse) SetStatus(s *Status) { r.Status = s }

func (r *InteractionResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *InteractionResponse) SetStatus(s *Status) { r.Status = s }

func (r *DeliveriesResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *DeliveriesResponse) SetStatus(s *Status) { r.Status = s }

func (r *UploadResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *UploadResponse) SetStatus(s *Status) { r.Status = s }
