package client

import (
	"context"
	"strconv"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/pb"
)

// UserID parses the issuer's business key. The RBAC subject belongs to a
// separate namespace and is never used to infer a user ID.
func UserID(id rpc.Identity) (int64, bool) {
	v, err := strconv.ParseInt(id.Key, 10, 64)
	return v, id.Type == "user" && err == nil && v > 0 && strconv.FormatInt(v, 10) == id.Key
}

// Identity resolves the authenticated actor without an RPC. Internal callers
// outside the gateway can still use the original token-based API.
func (c *Client) Identity(ctx context.Context, token string) (*pb.InspectSessionResponse, error) {
	if actor, ok := rpc.IdentityFromContext(ctx); ok {
		if id, valid := UserID(actor); valid {
			return &pb.InspectSessionResponse{UserId: id, DeviceId: actor.DeviceID}, nil
		}
	} else if token != "" && rpc.HeadersFromContext(ctx).FromService != "gateway" {
		return c.InspectSession(ctx, &pb.InspectSessionRequest{SessionToken: token})
	}
	return nil, &rpc.RemoteError{Source: "user", Code: int32(pb.ErrorCode_USER_UNAUTHENTICATED), Message: "user login required"}
}
