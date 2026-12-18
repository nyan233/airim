package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *ListGroupConversationsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *ListGroupConversationsResponse) SetStatus(s *Status) { r.Status = s }
func (r *AuthorizeMediaResponse) RPCError() error             { return r.GetStatus().RPCError() }
func (r *AuthorizeMediaResponse) SetStatus(s *Status)         { r.Status = s }

func (r *MessageResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *MessageResponse) SetStatus(s *Status) { r.Status = s }
func (r *PageResponse) RPCError() error        { return r.GetStatus().RPCError() }
func (r *PageResponse) SetStatus(s *Status)    { r.Status = s }
func (r *CursorResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *CursorResponse) SetStatus(s *Status)  { r.Status = s }
func (r *StatusResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *StatusResponse) SetStatus(s *Status)  { r.Status = s }
func (r *ReadResponse) RPCError() error        { return r.GetStatus().RPCError() }
func (r *ReadResponse) SetStatus(s *Status)    { r.Status = s }
func (r *ListResponse) RPCError() error        { return r.GetStatus().RPCError() }
func (r *ListResponse) SetStatus(s *Status)    { r.Status = s }

func (r *BlockResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BlockResponse) SetStatus(s *Status) { r.Status = s }

func (r *BlocksResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BlocksResponse) SetStatus(s *Status) { r.Status = s }

func (r *BoundaryResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BoundaryResponse) SetStatus(s *Status) { r.Status = s }

func (r *BatchSyncResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BatchSyncResponse) SetStatus(s *Status) { r.Status = s }
