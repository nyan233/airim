package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *GroupVoiceResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *GroupVoiceResponse) SetStatus(s *Status) { r.Status = s }

// Opt into infra/rpc's signed on-behalf identity without transmitting a token.
func (*RelayRequest) GetSessionToken() string { return "" }

func (r *RelayResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *RelayResponse) SetStatus(s *Status) { r.Status = s }

func (r *CallResponse) RPCError() error              { return r.GetStatus().RPCError() }
func (r *CallResponse) SetStatus(s *rpcerror.Status) { r.Status = s }
