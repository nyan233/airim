package client

import (
	"errors"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/user/client/pb"
)

func TestGatewayIdentityUsesBusinessKeyWithoutRPC(t *testing.T) {
	// A nil client makes any fallback to InspectSession fail the test.
	var c *Client
	ctx := rpc.WithHeaders(t.Context(), rpc.Headers{FromService: "gateway"})
	id := rpc.Identity{Type: "user", Key: "9007199254740993", RBACKey: "im:42", DeviceID: "phone"}
	got, err := c.Identity(rpc.WithIdentity(ctx, id), "ignored")
	if err != nil || got.UserId != 9007199254740993 || got.DeviceId != "phone" {
		t.Fatalf("unexpected user identity %v, %v", got, err)
	}
	for _, bad := range []rpc.Identity{{}, {Type: "admin", Key: "42"}, {Type: "user", Key: "im:42"}, {Type: "user", Key: "0"}, {Type: "user", Key: "+42"}, {Type: "user", Key: "001"}} {
		call := ctx
		if bad.Type != "" {
			call = rpc.WithIdentity(ctx, bad)
		}
		_, err := c.Identity(call, "forged")
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || remote.Source != "user" || remote.Code != int32(pb.ErrorCode_USER_UNAUTHENTICATED) {
			t.Fatalf("accepted invalid identity %v or lost status: %v", bad, err)
		}
	}
}
