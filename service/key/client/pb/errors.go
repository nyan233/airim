package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func (r *CheckRecipientsResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *CheckRecipientsResponse) SetStatus(s *Status) { r.Status = s }

func statusError(s *Status) error {
	if s.GetCode() == ErrorCode_KEY_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}

func (r *BundleResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *BundleResponse) SetStatus(s *Status) { r.Status = s }
func (r *ListResponse) RPCError() error       { return statusError(r.GetStatus()) }
func (r *ListResponse) SetStatus(s *Status)   { r.Status = s }
