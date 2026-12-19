package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *GroupResponse) RPCError() error        { return r.GetStatus().RPCError() }
func (r *GroupResponse) SetStatus(s *Status)    { r.Status = s }
func (r *MemberResponse) RPCError() error       { return r.GetStatus().RPCError() }
func (r *MemberResponse) SetStatus(s *Status)   { r.Status = s }
func (r *MembersResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *MembersResponse) SetStatus(s *Status)  { r.Status = s }
func (r *GroupsResponse) RPCError() error       { return r.GetStatus().RPCError() }
func (r *GroupsResponse) SetStatus(s *Status)   { r.Status = s }
func (r *AccessResponse) RPCError() error       { return r.GetStatus().RPCError() }
func (r *AccessResponse) SetStatus(s *Status)   { r.Status = s }
func (r *DeliveryResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *DeliveryResponse) SetStatus(s *Status) { r.Status = s }

func (r *BindSubscriptionsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *BindSubscriptionsResponse) SetStatus(s *Status) { r.Status = s }

func (r *PushTargetsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *PushTargetsResponse) SetStatus(s *Status) { r.Status = s }
