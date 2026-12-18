package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *DeliveryBatchResponse) SetStatus(s *Status) { r.Status = s }
func (r *DeliveryResponse) SetStatus(s *Status)      { r.Status = s }

func statusError(s *Status) error {
	source := s.GetSource()
	if source == "" {
		source = "mq"
	}
	return rpcerror.FromStatus(source, s.GetCode(), s.GetMessage())
}

func (r *PublishResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *AdminResponse) RPCError() error        { return statusError(r.GetStatus()) }
func (r *PublishBatchResponse) RPCError() error { return statusError(r.GetStatus()) }
