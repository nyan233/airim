package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *Response) SetStatus(s *Status)        { r.Status = s }
func (r *Response) RPCError() error            { return r.GetStatus().RPCError() }
func (r *ExecuteResponse) SetStatus(s *Status) { r.Status = s }
func (r *ExecuteResponse) RPCError() error     { return r.GetStatus().RPCError() }
