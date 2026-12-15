package pb

import "github.com/nyan233/airim/infra/rpc/rpcerror"

type Status = rpcerror.Status

func (r *UploadResponse) RPCError() error     { return r.GetStatus().RPCError() }
func (r *UploadResponse) SetStatus(s *Status) { r.Status = s }
func (r *AssetResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *AssetResponse) SetStatus(s *Status)  { r.Status = s }
func (r *ChunkResponse) RPCError() error      { return r.GetStatus().RPCError() }
func (r *ChunkResponse) SetStatus(s *Status)  { r.Status = s }
