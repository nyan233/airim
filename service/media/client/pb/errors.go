package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

func statusError(s *Status) error {
	if s.GetCode() == ErrorCode_MEDIA_SUCCESS {
		return nil
	}
	return &rpcerror.RemoteError{Source: s.Source, Code: int32(s.Code), Message: s.Message}
}

func (r *UploadResponse) RPCError() error     { return statusError(r.GetStatus()) }
func (r *UploadResponse) SetStatus(s *Status) { r.Status = s }
func (r *AssetResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *AssetResponse) SetStatus(s *Status)  { r.Status = s }
func (r *ChunkResponse) RPCError() error      { return statusError(r.GetStatus()) }
func (r *ChunkResponse) SetStatus(s *Status)  { r.Status = s }
