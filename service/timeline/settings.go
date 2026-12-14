package timeline

import (
	"context"

	db "github.com/nyan233/airim/infra/service/database/client"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/timeline/client/pb"
)

func (s *Server) GetSettings(ctx context.Context, req *pb.SettingsRequest) (*pb.SettingsResponse, error) {
	out := &pb.SettingsResponse{}
	err := s.read(ctx, req, func(q *query) error {
		a, err := q.account(q.viewer)
		if err != nil {
			return err
		}
		out.VisibilityWindow, out.Version = pb.VisibilityWindow(a.VisibilityWindow), a.Version
		return nil
	})
	return out, err
}

func (s *Server) SetSettings(ctx context.Context, req *pb.SetSettingsRequest) (*pb.SettingsResponse, error) {
	out := &pb.SettingsResponse{}
	err := s.write(ctx, req, out, func(q *query) error {
		if req.VisibilityWindow < 1 || req.VisibilityWindow > pb.VisibilityWindow_WINDOW_ALL {
			return invalid("invalid visibility window")
		}
		a, err := q.account(q.viewer)
		if err != nil {
			return err
		}
		if a.Version != req.ExpectedVersion {
			return versionConflict()
		}
		a.VisibilityWindow, a.Version, a.UpdatedAtMs = int64(req.VisibilityWindow), a.Version+1, q.at
		q.dirty[q.viewer] = true
		out.VisibilityWindow, out.Version = req.VisibilityWindow, a.Version
		if err := q.queue("timeline.settings.changed", q.viewer, q.viewer, "", ""); err != nil {
			return err
		}
		return q.queue("timeline.invalidated", 0, q.viewer, "", "")
	})
	return out, err
}

func (s *Server) GetPeerPermission(ctx context.Context, req *pb.PeerPermissionRequest) (*pb.PermissionResponse, error) {
	out := &pb.PermissionResponse{}
	err := s.read(ctx, req, func(q *query) error {
		if req.PeerId <= 0 || req.PeerId == q.viewer {
			return invalid("invalid peer")
		}
		p, err := q.permission(q.viewer, req.PeerId)
		if err != nil {
			return err
		}
		out.PeerId, out.AllowView, out.Version = p.PeerId, p.AllowView, p.Version
		return nil
	})
	return out, err
}

func (s *Server) SetPeerPermission(ctx context.Context, req *pb.SetPeerPermissionRequest) (*pb.PermissionResponse, error) {
	out := &pb.PermissionResponse{}
	err := s.write(ctx, req, out, func(q *query) error {
		if req.PeerId <= 0 || req.PeerId == q.viewer || req.AllowView == nil {
			return invalid("peer_id and allow_view required")
		}
		rel, err := s.contacts.CheckRelationship(ctx, &contactpb.RelationshipRequest{UserId: q.viewer, PeerId: req.PeerId})
		if err != nil {
			return err
		}
		if !rel.GetAccepted() {
			return forbidden()
		}
		p, err := q.permission(q.viewer, req.PeerId)
		if err != nil {
			return err
		}
		if p.Version != req.ExpectedVersion {
			return versionConflict()
		}
		out.PeerId, out.AllowView, out.Version = p.PeerId, p.AllowView, p.Version
		if p.AllowView == *req.AllowView {
			return nil
		}
		if _, err = q.account(q.viewer); err != nil {
			return err
		}
		q.dirty[q.viewer] = true
		p.AllowView, p.Version, p.UpdatedAtMs = *req.AllowView, p.Version+1, q.at
		if p.Version == 1 {
			_, err = q.tx.Insert(ctx, p)
		} else {
			var r db.Result
			r, err = q.tx.Update(ctx, p, db.Set{"allow_view": p.AllowView, "version": p.Version, "updated_at_ms": q.at}, eq("record_key", p.RecordKey), eq("version", req.ExpectedVersion))
			if err == nil && r.RowsAffected != 1 {
				return db.ErrTransactionConflict
			}
		}
		if err != nil {
			return err
		}
		out.AllowView, out.Version = p.AllowView, p.Version
		if err = q.queue("timeline.settings.changed", q.viewer, q.viewer, "", ""); err != nil {
			return err
		}
		return q.queue("timeline.invalidated", req.PeerId, q.viewer, "", "")
	})
	return out, err
}
