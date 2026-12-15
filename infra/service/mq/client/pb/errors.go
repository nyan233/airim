package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func (s *Status) RPCError() error {
	if s == nil || s.Code == ErrorCode_MQ_SUCCESS {
		return nil
	}
	source := s.Source
	if source == "" {
		source = "mq"
	}
	return &rpcerror.RemoteError{Source: source, Code: int32(s.Code), Message: s.Message}
}
func (r *PublishResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *AdminResponse) RPCError() error        { return r.GetStatus().RPCError() }
func (r *PublishBatchResponse) RPCError() error { return r.GetStatus().RPCError() }
