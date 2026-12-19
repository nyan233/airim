package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *RegisterResponse) RPCError() error         { return r.GetStatus().RPCError() }
func (r *DeviceResponse) RPCError() error           { return r.GetStatus().RPCError() }
func (r *ListDevicesResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *BatchListDevicesResponse) RPCError() error { return r.GetStatus().RPCError() }
func (r *BatchPublishResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *PublishResponse) RPCError() error          { return r.GetStatus().RPCError() }
func (r *NodeStatusResponse) RPCError() error       { return r.GetStatus().RPCError() }

// HintError ignores devices that can catch up on their next sync.
// Only MQTT owns the device availability codes.
func (r *PublishResult) HintError() error {
	s := r.GetStatus()
	if s.GetSource() == "mqtt" {
		switch ErrorCode(s.GetCode()) {
		case ErrorCode_MQTT_OFFLINE, ErrorCode_MQTT_DEVICE_INACTIVE, ErrorCode_MQTT_NOT_FOUND:
			return nil
		}
	}
	return s.RPCError()
}

func (r *SetSubscriptionsResponse) RPCError() error    { return r.GetStatus().RPCError() }
func (r *PublishSubscriptionResponse) RPCError() error { return r.GetStatus().RPCError() }
