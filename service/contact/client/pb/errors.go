package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *ContactResponse) RPCError() error          { return r.GetStatus().RPCError() }
func (r *ContactResponse) SetStatus(s *Status)      { r.Status = s }
func (r *ListResponse) RPCError() error             { return r.GetStatus().RPCError() }
func (r *ListResponse) SetStatus(s *Status)         { r.Status = s }
func (r *RelationshipResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *RelationshipResponse) SetStatus(s *Status) { r.Status = s }

func (r *FriendsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *FriendsResponse) SetStatus(s *Status) { r.Status = s }
