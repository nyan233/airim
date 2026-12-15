package contact

import (
	"context"
	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	"github.com/nyan233/airim/service/contact/client/model"
	"github.com/nyan233/airim/service/contact/client/pb"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

func (s *Server) InstallBot(ctx context.Context, req *pb.PeerRequest) (*pb.ContactResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "bot" {
		return nil, reject(pb.ErrorCode_CONTACT_FORBIDDEN, "bot service required")
	}
	owner, err := s.authenticate(ctx, req.GetSessionToken(), req.GetPeerId())
	if err != nil {
		return nil, err
	}
	p, err := s.users.GetProfile(ctx, &userpb.GetProfileRequest{UserId: req.PeerId})
	if err != nil {
		return nil, err
	}
	if !p.GetProfile().GetIsBot() {
		return nil, reject(pb.ErrorCode_CONTACT_FORBIDDEN, "bot target required")
	}
	if err = s.allowApplication(ctx, owner, req.PeerId); err != nil {
		return nil, err
	}
	return s.change(ctx, owner, req.PeerId, "", func(row *model.Pair, now int64) (db.Set, error) {
		if row.State == accepted {
			return nil, nil
		}
		row.State = accepted
		// An installation has no pending application or greeting.
		row.RequestedBy = 0
		row.ApplicationVersion++
		row.AcceptedAtMs = now
		return db.Set{"state": accepted, "requested_by": row.RequestedBy, "application_version": row.ApplicationVersion, "accepted_at_ms": now}, nil
	})
}
