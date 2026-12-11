package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func asError(status *Status) error {
	if status == nil || status.Code == ErrorCode_MQTT_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{Source: status.Source, Code: int32(status.Code), Message: status.Message}
}
func (r *RegisterResponse) RPCError() error    { return asError(r.Status) }
func (r *DeviceResponse) RPCError() error      { return asError(r.Status) }
func (r *ListDevicesResponse) RPCError() error { return asError(r.Status) }
func (r *PublishResponse) RPCError() error     { return asError(r.Status) }
func (r *NodeStatusResponse) RPCError() error  { return asError(r.Status) }
