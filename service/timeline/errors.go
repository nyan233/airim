package timeline

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/timeline/client/pb"
)

func reject(code pb.ErrorCode, explanation string) error {
	return &rpc.RemoteError{Source: ServiceName, Code: int32(code), Message: explanation}
}

func rpcResult[T any, P interface {
	*T
	SetStatus(*pb.Status)
}](ctx context.Context, response P, err error) (P, error) {
	if err == nil {
		return response, nil
	}
	remote := rpc.PublicError(ctx, ServiceName, err)
	response = new(T)
	response.SetStatus(&pb.Status{Source: remote.Source, Code: pb.ErrorCode(remote.Code), Message: remote.Message})
	return response, nil
}
