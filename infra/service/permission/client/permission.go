package client

import (
	"context"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/service/permission/client/pb"
)

const (
	RoleUser       = "user"
	RoleOperator   = "operator"
	RoleOps        = "ops"
	RoleAdmin      = "admin"
	RoleSuperadmin = "superadmin"
)

// Allowed returns false and an error on RPC/storage failures.
func (c *Client) Allowed(ctx context.Context, key, permission string) (bool, error) {
	res, err := c.Check(ctx, &pb.CheckRequest{Key: key, Permissions: []string{permission}})
	if err != nil {
		return false, err
	}
	return res.AllAllowed, nil
}

// Require returns a typed error when the subject is denied.
func (c *Client) Require(ctx context.Context, key, permission string) error {
	allowed, err := c.Allowed(ctx, key, permission)
	if err != nil {
		return err
	}
	if !allowed {
		return &rpc.RemoteError{Source: "permission", Code: int32(pb.ErrorCode_PERMISSION_DENIED), Message: "permission denied"}
	}
	return nil
}
