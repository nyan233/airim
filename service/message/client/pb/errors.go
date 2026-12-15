package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func (r *ListGroupConversationsResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *ListGroupConversationsResponse) SetStatus(s *Status) { r.Status = s }
func (r *AuthorizeMediaResponse) RPCError() error             { return statusError(r.GetStatus()) }
func (r *AuthorizeMediaResponse) SetStatus(s *Status)         { r.Status = s }

func statusError(s *Status) error {
	if s.GetCode() == ErrorCode_MESSAGE_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}

func (r *MessageResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *MessageResponse) SetStatus(s *Status) { r.Status = s }
func (r *PageResponse) RPCError() error        { return statusError(r.GetStatus()) }
func (r *PageResponse) SetStatus(s *Status)    { r.Status = s }
func (r *CursorResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *CursorResponse) SetStatus(s *Status)  { r.Status = s }
func (r *StatusResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *StatusResponse) SetStatus(s *Status)  { r.Status = s }
func (r *ReadResponse) RPCError() error        { return statusError(r.GetStatus()) }
func (r *ReadResponse) SetStatus(s *Status)    { r.Status = s }
func (r *ListResponse) RPCError() error        { return statusError(r.GetStatus()) }
func (r *ListResponse) SetStatus(s *Status)    { r.Status = s }

func (r *BlockResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *BlockResponse) SetStatus(s *Status) { r.Status = s }

func (r *BlocksResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *BlocksResponse) SetStatus(s *Status) { r.Status = s }

func (r *BoundaryResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *BoundaryResponse) SetStatus(s *Status) { r.Status = s }
