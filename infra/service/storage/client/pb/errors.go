package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *ApplyUploadResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *ApplyUploadResponse) SetStatus(s *Status) { r.Status = s }
func (r *UploadResult) RPCError() error            { return r.GetStatus().RPCError() }
func (r *UploadResult) SetStatus(s *Status)        { r.Status = s }
func (r *ConfigResponse) RPCError() error          { return r.GetStatus().RPCError() }
func (r *ConfigResponse) SetStatus(s *Status)      { r.Status = s }
func (r *DownloadResponse) RPCError() error        { return r.GetStatus().RPCError() }
func (r *DownloadResponse) SetStatus(s *Status)    { r.Status = s }
