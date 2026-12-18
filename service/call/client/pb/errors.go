package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func (r *CallResponse) RPCError() error              { return r.GetStatus().RPCError() }
func (r *CallResponse) SetStatus(s *rpcerror.Status) { r.Status = s }
