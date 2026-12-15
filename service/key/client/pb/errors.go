package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *CheckRecipientsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *CheckRecipientsResponse) SetStatus(s *Status) { r.Status = s }

func (r *BundleResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BundleResponse) SetStatus(s *Status) { r.Status = s }
func (r *ListResponse) RPCError() error       { return r.GetStatus().RPCError() }
func (r *ListResponse) SetStatus(s *Status)   { r.Status = s }
