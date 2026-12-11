package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func statusError(s *Status) error {
	if s.GetCode() == ErrorCode_GROUP_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}

func (r *GroupResponse) RPCError() error        { return statusError(r.GetStatus()) }
func (r *GroupResponse) SetStatus(s *Status)    { r.Status = s }
func (r *MemberResponse) RPCError() error       { return statusError(r.GetStatus()) }
func (r *MemberResponse) SetStatus(s *Status)   { r.Status = s }
func (r *MembersResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *MembersResponse) SetStatus(s *Status)  { r.Status = s }
func (r *GroupsResponse) RPCError() error       { return statusError(r.GetStatus()) }
func (r *GroupsResponse) SetStatus(s *Status)   { r.Status = s }
func (r *AccessResponse) RPCError() error       { return statusError(r.GetStatus()) }
func (r *AccessResponse) SetStatus(s *Status)   { r.Status = s }
func (r *DeliveryResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *DeliveryResponse) SetStatus(s *Status) { r.Status = s }
