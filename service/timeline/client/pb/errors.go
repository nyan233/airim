package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func statusError(s *Status) error {
	if s.GetCode() == ErrorCode_TIMELINE_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}

func (r *AuthorizeMediaResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *AuthorizeMediaResponse) SetStatus(s *Status) { r.Status = s }

func (r *FeedResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *FeedResponse) SetStatus(s *Status) { r.Status = s }

func (r *InteractionResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *InteractionResponse) SetStatus(s *Status) { r.Status = s }

func (r *InteractionsResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *InteractionsResponse) SetStatus(s *Status) { r.Status = s }

func (r *NotificationsResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *NotificationsResponse) SetStatus(s *Status) { r.Status = s }

func (r *PermissionResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *PermissionResponse) SetStatus(s *Status) { r.Status = s }

func (r *PostResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *PostResponse) SetStatus(s *Status) { r.Status = s }

func (r *SettingsResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *SettingsResponse) SetStatus(s *Status) { r.Status = s }

func (r *VisibilityResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *VisibilityResponse) SetStatus(s *Status) { r.Status = s }
