package user

import (
	"context"
	"errors"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/pb"
)

func userError(err error) error {
	var code pb.ErrorCode
	switch {
	case errors.Is(err, ErrInvalidArgument):
		code = pb.ErrorCode_USER_INVALID_ARGUMENT
	case errors.Is(err, ErrUnauthenticated):
		code = pb.ErrorCode_USER_UNAUTHENTICATED
	case errors.Is(err, ErrAccountDisabled):
		code = pb.ErrorCode_USER_ACCOUNT_DISABLED
	case errors.Is(err, ErrInvitationCodeInvalid):
		code = pb.ErrorCode_USER_INVITATION_CODE_INVALID
	case errors.Is(err, ErrInvitationCodeUsed):
		code = pb.ErrorCode_USER_INVITATION_CODE_USED
	case errors.Is(err, ErrInvitationCodeDisabled):
		code = pb.ErrorCode_USER_INVITATION_CODE_DISABLED
	case errors.Is(err, ErrNotFound):
		code = pb.ErrorCode_USER_NOT_FOUND
	case errors.Is(err, ErrConflict):
		code = pb.ErrorCode_USER_CONFLICT
	default:
		return err
	}
	return reject(code, err.Error())
}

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
	err = userError(err)
	remote := rpc.PublicError(ctx, ServiceName, err)
	response = new(T)
	response.SetStatus(&pb.Status{Source: remote.Source, Code: pb.ErrorCode(remote.Code), Message: remote.Message})
	return response, nil
}
