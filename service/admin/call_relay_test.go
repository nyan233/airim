package admin

import (
	"errors"
	"testing"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/admin/client/pb"
	cpb "github.com/nyan233/airim/service/call/client/pb"
)

func TestRelayPermissions(t *testing.T) {
	s := new(Server)
	for _, policy := range []*cpb.RelayPolicy{nil, {Enabled: true}} {
		_, err := s.ManageCallRelay(t.Context(), &pb.CallRelayRequest{Policy: policy})
		var remote *rpc.RemoteError
		if !errors.As(err, &remote) || remote.Code != int32(pb.ErrorCode_ADMIN_UNAUTHENTICATED) {
			t.Fatalf("missing session: %v", err)
		}
	}
	_, err := s.configPath("call", "relay_policy")
	var remote *rpc.RemoteError
	if !errors.As(err, &remote) || remote.Code != int32(pb.ErrorCode_ADMIN_FORBIDDEN) {
		t.Fatal("relay policy exposed in generic JSON editor")
	}
}
