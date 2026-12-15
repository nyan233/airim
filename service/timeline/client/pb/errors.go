package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *AuthorizeMediaResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *AuthorizeMediaResponse) SetStatus(s *Status) { r.Status = s }

func (r *FeedResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *FeedResponse) SetStatus(s *Status) { r.Status = s }

func (r *InteractionResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *InteractionResponse) SetStatus(s *Status) { r.Status = s }

func (r *InteractionsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *InteractionsResponse) SetStatus(s *Status) { r.Status = s }

func (r *NotificationsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *NotificationsResponse) SetStatus(s *Status) { r.Status = s }

func (r *PermissionResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *PermissionResponse) SetStatus(s *Status) { r.Status = s }

func (r *PostResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *PostResponse) SetStatus(s *Status) { r.Status = s }

func (r *SettingsResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *SettingsResponse) SetStatus(s *Status) { r.Status = s }

func (r *VisibilityResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *VisibilityResponse) SetStatus(s *Status) { r.Status = s }
