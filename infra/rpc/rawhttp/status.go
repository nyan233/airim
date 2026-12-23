package rawhttp

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func (r *RawRsp) RPCError() error              { return r.GetStatus().RPCError() }
func (r *RawRsp) SetStatus(s *rpcerror.Status) { r.Status = s }
