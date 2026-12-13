package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func (r *RegisterServiceResponse) SetStatus(status *Status) { r.Status = status }
func (r *ListRoutesResponse) SetStatus(status *Status)      { r.Status = status }
func (r *RouteResponse) SetStatus(status *Status)           { r.Status = status }

func (r *RegisterServiceResponse) RPCError() error { return statusError(r.GetStatus()) }
func (r *ListRoutesResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *RouteResponse) RPCError() error           { return statusError(r.GetStatus()) }

func statusError(status *Status) error {
	if status.GetCode() == ErrorCode_GATEWAY_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{
		Source: status.GetSource(), Code: int32(status.GetCode()), Message: status.GetMessage(),
	}
}
