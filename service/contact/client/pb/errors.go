package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func statusError(s *Status) error {
	if s.GetCode() == ErrorCode_CONTACT_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}

func (r *ContactResponse) RPCError() error          { return statusError(r.GetStatus()) }
func (r *ContactResponse) SetStatus(s *Status)      { r.Status = s }
func (r *ListResponse) RPCError() error             { return statusError(r.GetStatus()) }
func (r *ListResponse) SetStatus(s *Status)         { r.Status = s }
func (r *RelationshipResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *RelationshipResponse) SetStatus(s *Status) { r.Status = s }

func (r *FriendsResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *FriendsResponse) SetStatus(s *Status) { r.Status = s }
