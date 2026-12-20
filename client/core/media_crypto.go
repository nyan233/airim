package core

import (
	"github.com/nyan233/airim/client/pb"
	"github.com/nyan233/airim/infra/filetransfer"
)

const MediaPlainChunk = filetransfer.PlainChunk

func GenerateMediaKey() (*pb.MediaKey, error) {
	k := filetransfer.NewKey()
	return &pb.MediaKey{Key: k.Key, NoncePrefix: k.Prefix, ContextId: k.Context}, nil
}
func TransformMediaChunk(req *pb.MediaChunkRequest) (*pb.MediaChunkResponse, error) {
	a := req.GetKey()
	k := filetransfer.Key{Key: a.GetKey(), Prefix: a.GetNoncePrefix(), Context: a.GetContextId()}
	b, err := k.Transform(req.GetPlaintextSize(), req.GetIndex(), req.GetData(), req.GetDecrypt())
	if err != nil {
		return nil, err
	}
	return &pb.MediaChunkResponse{Data: b}, nil
}
