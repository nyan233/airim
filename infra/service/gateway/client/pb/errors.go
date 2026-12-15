package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func (r *RegisterServiceResponse) SetStatus(status *Status) { r.Status = status }
func (r *ListRoutesResponse) SetStatus(status *Status)      { r.Status = status }
func (r *RouteResponse) SetStatus(status *Status)           { r.Status = status }

func (r *RegisterServiceResponse) RPCError() error { return r.GetStatus().RPCError() }
func (r *ListRoutesResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *RouteResponse) RPCError() error           { return r.GetStatus().RPCError() }

func (s *Status) RPCError() error {
	return rpcerror.FromStatus(s.GetSource(), s.GetCode(), s.GetMessage())
}
