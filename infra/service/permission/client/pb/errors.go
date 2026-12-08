package pb

import "github.com/nyan233/airim/infra/rpc"

func statusError(s *Status) error {
	if s == nil || s.Code == ErrorCode_PERMISSION_SUCCESS {
		return nil
	}
	return &rpc.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}

func (r *RoleResponse) RPCError() error         { return statusError(r.Status) }
func (r *ListRolesResponse) RPCError() error    { return statusError(r.Status) }
func (r *SubjectResponse) RPCError() error      { return statusError(r.Status) }
func (r *ListSubjectsResponse) RPCError() error { return statusError(r.Status) }
func (r *CheckResponse) RPCError() error        { return statusError(r.Status) }
func (r *NodeStatusResponse) RPCError() error   { return statusError(r.Status) }
