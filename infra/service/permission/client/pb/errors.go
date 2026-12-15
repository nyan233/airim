package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *RoleResponse) RPCError() error         { return r.GetStatus().RPCError() }
func (r *ListRolesResponse) RPCError() error    { return r.GetStatus().RPCError() }
func (r *SubjectResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *ListSubjectsResponse) RPCError() error { return r.GetStatus().RPCError() }
func (r *CheckResponse) RPCError() error        { return r.GetStatus().RPCError() }
func (r *NodeStatusResponse) RPCError() error   { return r.GetStatus().RPCError() }
