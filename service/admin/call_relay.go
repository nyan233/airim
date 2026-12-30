package admin

import (
	"context"
	"os"
	"strconv"

	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/service/admin/client/pb"
	call "github.com/nyan233/airim/service/call/client"
	cpb "github.com/nyan233/airim/service/call/client/pb"
)

func (s *Server) ManageCallRelay(ctx context.Context, r *pb.CallRelayRequest) (*pb.CallRelayResponse, error) {
	grant := "admin.call.read"
	if r.GetPolicy() != nil {
		grant = "admin.call.write"
	}
	actor, err := s.authorize(ctx, r.GetSessionToken(), grant)
	if err != nil {
		return nil, err
	}
	if r.Policy != nil && (r.ExpectedVersion == nil || !validReason(r.Reason)) {
		return nil, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "expected version and reason required")
	}
	ctx = rpc.WithIdentity(ctx, rpc.Identity{Type: "admin", Key: strconv.FormatInt(actor.Id, 10), RBACKey: subjectKey(actor.Id)})
	out, err := call.NewClient(os.Getenv("AIRIM_CALL_ADDR")).ManageRelay(ctx, &cpb.RelayRequest{Policy: r.Policy, ExpectedVersion: r.ExpectedVersion})
	if err != nil {
		return nil, err
	}
	if r.Policy != nil {
		audit(ctx, actor.Id, "update_relay_policy", "call/relay_policy", r.Reason)
	}
	writable := r.Policy != nil || actor.Account == rootAccount || s.permissions.Require(ctx, subjectKey(actor.Id), "admin.call.write") == nil
	return &pb.CallRelayResponse{State: out.State, CanWrite: writable}, nil
}
