package key

import (
	"bytes"
	"context"
	"crypto/ecdh"
	"crypto/ed25519"
	"crypto/sha256"
	"fmt"
	"os"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	contact "github.com/nyan233/airim/service/contact/client"
	contactpb "github.com/nyan233/airim/service/contact/client/pb"
	"github.com/nyan233/airim/service/key/client/model"
	"github.com/nyan233/airim/service/key/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	userpb "github.com/nyan233/airim/service/user/client/pb"
)

type Server struct {
	db       *db.ORM
	users    *user.Client
	contacts *contact.Client
	mqtt     *mqtt.Client
}

func NewFromEnv(ctx context.Context) (_ *Server, err error) {
	orm, err := db.Open(ctx)
	if err != nil {
		return nil, err
	}
	defer func() {
		if err != nil {
			_ = orm.Close()
		}
	}()
	s := &Server{
		db: orm, users: user.NewClient(os.Getenv("AIRIM_USER_ADDR")),
		contacts: contact.NewClient(os.Getenv("AIRIM_CONTACT_ADDR")), mqtt: mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR")),
	}
	err = s.db.Migrate(ctx,
		`CREATE TABLE IF NOT EXISTS key_device_bundles (device_id TEXT PRIMARY KEY, user_id INTEGER NOT NULL,
			version INTEGER NOT NULL, identity_key BLOB NOT NULL, agreement_key BLOB NOT NULL, signature BLOB NOT NULL, revoked BOOLEAN NOT NULL)`,
		`CREATE INDEX IF NOT EXISTS key_user_devices ON key_device_bundles(user_id, revoked, device_id)`,
	)
	if err != nil {
		return nil, err
	}
	return s, nil
}

func (s *Server) Close() { _ = s.db.Close() }

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func view(row *model.Bundle) *pb.Bundle {
	res := &pb.Bundle{UserId: row.UserId, DeviceId: row.DeviceId, Version: row.Version, Revoked: row.Revoked}
	if !row.Revoked {
		res.IdentityPublicKey, res.AgreementPublicKey, res.Signature = row.IdentityKey, row.AgreementKey, row.Signature
		hash := sha256.Sum256(row.IdentityKey)
		res.Fingerprint = hash[:]
	}
	return res
}

func (s *Server) device(ctx context.Context, token string) (*userpb.InspectSessionResponse, error) {
	session, err := s.users.Identity(ctx, token)
	if err != nil {
		return nil, err
	}
	if session.DeviceId == "" {
		return nil, reject(pb.ErrorCode_KEY_FORBIDDEN, "device login required")
	}
	return session, nil
}

func validAgreement(public []byte) bool {
	key, err := ecdh.X25519().NewPublicKey(public)
	if err != nil {
		return false
	}
	// Exercise the implementation's low-order public-key check. This scalar
	// is a fixed validation probe and is never used for client agreement.
	probe, _ := ecdh.X25519().NewPrivateKey(make([]byte, 32))
	_, err = probe.ECDH(key)
	return err == nil
}

func (s *Server) Publish(ctx context.Context, req *pb.PublishRequest) (*pb.BundleResponse, error) {
	device, err := s.device(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if req.GetExpectedVersion() < 0 || req.GetExpectedVersion() == int64(^uint64(0)>>1) ||
		len(req.GetIdentityPublicKey()) != ed25519.PublicKeySize || !validAgreement(req.GetAgreementPublicKey()) {
		return nil, reject(pb.ErrorCode_KEY_INVALID_ARGUMENT, "invalid public bundle")
	}
	proof := append([]byte(fmt.Sprintf("airim-device-bundle-v1\n%d\n%s\n%d\n", device.UserId, device.DeviceId, req.ExpectedVersion+1)), req.AgreementPublicKey...)
	if !ed25519.Verify(req.IdentityPublicKey, proof, req.GetSignature()) {
		return nil, reject(pb.ErrorCode_KEY_INVALID_ARGUMENT, "public bundle signature could not be verified")
	}
	res := &pb.BundleResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		current, err := db.First[model.Bundle](ctx, tx, eq("device_id", device.DeviceId))
		if err != nil {
			return err
		}
		row := &model.Bundle{UserId: device.UserId, DeviceId: device.DeviceId, Version: req.ExpectedVersion + 1,
			IdentityKey: req.IdentityPublicKey, AgreementKey: req.AgreementPublicKey, Signature: req.Signature}
		if current == nil {
			if req.ExpectedVersion != 0 {
				return reject(pb.ErrorCode_KEY_VERSION_CONFLICT, "unexpected bundle version")
			}
			_, err = tx.Insert(ctx, row)
		} else {
			if current.UserId != device.UserId {
				return reject(pb.ErrorCode_KEY_FORBIDDEN, "device owner mismatch")
			}
			if !current.Revoked && current.Version == row.Version && bytes.Equal(current.IdentityKey, row.IdentityKey) &&
				bytes.Equal(current.AgreementKey, row.AgreementKey) && bytes.Equal(current.Signature, row.Signature) {
				res.Bundle = view(current)
				return nil
			}
			if current.Version != req.ExpectedVersion {
				return reject(pb.ErrorCode_KEY_VERSION_CONFLICT, "unexpected bundle version")
			}
			_, err = tx.Update(ctx, row, db.Set{"version": row.Version, "identity_key": row.IdentityKey, "agreement_key": row.AgreementKey,
				"signature": row.Signature, "revoked": false}, eq("device_id", device.DeviceId))
		}
		res.Bundle = view(row)
		return err
	})
	return res, err
}

func (s *Server) Revoke(ctx context.Context, req *pb.RevokeRequest) (*pb.BundleResponse, error) {
	device, err := s.device(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if req.GetExpectedVersion() <= 0 || req.GetExpectedVersion() == int64(^uint64(0)>>1) {
		return nil, reject(pb.ErrorCode_KEY_INVALID_ARGUMENT, "invalid version")
	}
	res := &pb.BundleResponse{}
	err = s.db.Transact(ctx, false, func(tx *db.Tx) error {
		row, err := db.First[model.Bundle](ctx, tx, eq("device_id", device.DeviceId), eq("user_id", device.UserId))
		if err != nil {
			return err
		}
		if row == nil {
			return reject(pb.ErrorCode_KEY_NOT_FOUND, "bundle not found")
		}
		if row.Revoked && row.Version == req.ExpectedVersion+1 {
			res.Bundle = view(row)
			return nil
		}
		if row.Version != req.ExpectedVersion || row.Revoked {
			return reject(pb.ErrorCode_KEY_VERSION_CONFLICT, "unexpected bundle version")
		}
		row.Version++
		row.Revoked = true
		res.Bundle = view(row)
		_, err = tx.Update(ctx, row, db.Set{"version": row.Version, "revoked": true}, eq("device_id", device.DeviceId))
		return err
	})
	return res, err
}

func (s *Server) allowLookup(ctx context.Context, caller, peer int64) error {
	if caller == peer {
		return nil
	}
	relation, err := s.contacts.CheckRelationship(ctx, &contactpb.RelationshipRequest{UserId: caller, PeerId: peer})
	if err != nil {
		return err
	}
	if !relation.GetAccepted() {
		return reject(pb.ErrorCode_KEY_FORBIDDEN, "approved contact required")
	}
	policy, err := s.users.GetChatPolicy(ctx, &userpb.ChatPolicyRequest{UserId: caller, PeerId: peer})
	if err != nil {
		return err
	}
	if policy.Blocked {
		return reject(pb.ErrorCode_KEY_FORBIDDEN, "key lookup is not allowed")
	}
	return nil
}

func (s *Server) List(ctx context.Context, req *pb.ListRequest) (*pb.ListResponse, error) {
	session, err := s.users.Identity(ctx, req.GetSessionToken())
	if err != nil {
		return nil, err
	}
	if req.GetUserId() <= 0 || req.GetLimit() > 100 ||
		(req.GetAfterDeviceId() != "" && !mqtt.DeviceIDPattern.MatchString(req.GetAfterDeviceId())) {
		return nil, reject(pb.ErrorCode_KEY_INVALID_ARGUMENT, "invalid owner, cursor or limit")
	}
	if err := s.allowLookup(ctx, session.UserId, req.UserId); err != nil {
		return nil, err
	}
	n := req.GetLimit()
	if n == 0 {
		n = 50
	}
	limit := n + 1
	where := []db.Where{eq("user_id", req.UserId), {Column: "device_id", Comparison: db.Greater, Value: req.AfterDeviceId}}
	if session.UserId != req.UserId {
		where = append(where, eq("revoked", false))
	}
	var rows []model.Bundle
	if err := s.db.Select(ctx, &rows, db.Query{Where: where, Order: []db.Order{{Column: "device_id"}}, Limit: &limit}); err != nil {
		return nil, err
	}
	res := &pb.ListResponse{}
	if len(rows) > int(n) {
		rows = rows[:n]
		res.NextDeviceId = rows[n-1].DeviceId
	}
	candidates := make(map[string]bool)
	for _, row := range rows {
		if !row.Revoked {
			candidates[row.DeviceId] = true
		}
	}
	devices, err := s.recipientDevices(ctx, req.UserId, req.AfterDeviceId, candidates, false)
	if err != nil {
		return nil, err
	}
	for i := range rows {
		bundle := view(&rows[i])
		online, eligible := devices[bundle.DeviceId]
		// Keep the owner's complete registration history, including revoked
		// bundles. A peer may see an empty page with a non-empty cursor.
		if session.UserId != req.UserId && !eligible {
			continue
		}
		bundle.Online = online
		res.Bundles = append(res.Bundles, bundle)
	}
	return res, nil
}

func (s *Server) CheckRecipients(ctx context.Context, req *pb.CheckRecipientsRequest) (*pb.CheckRecipientsResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService != "message" {
		return nil, reject(pb.ErrorCode_KEY_FORBIDDEN, "internal method")
	}
	if req.GetSenderId() <= 0 || req.GetPeerId() <= 0 || req.GetSenderId() == req.GetPeerId() || len(req.GetRecipients()) == 0 || len(req.GetRecipients()) > 32 {
		return nil, reject(pb.ErrorCode_KEY_INVALID_ARGUMENT, "invalid recipients")
	}
	peerDevices := make(map[string]bool)
	err := s.db.Transact(ctx, true, func(tx *db.Tx) error {
		for _, target := range req.GetRecipients() {
			bundle, err := db.First[model.Bundle](ctx, tx, eq("device_id", target.GetDeviceId()))
			if err != nil {
				return err
			}
			if bundle == nil || bundle.Revoked || bundle.Version != target.GetBundleVersion() || (bundle.UserId != req.SenderId && bundle.UserId != req.PeerId) {
				return reject(pb.ErrorCode_KEY_FORBIDDEN, "unavailable recipient bundle")
			}
			if bundle.UserId == req.PeerId {
				peerDevices[bundle.DeviceId] = true
			}
		}
		if len(peerDevices) == 0 {
			return reject(pb.ErrorCode_KEY_FORBIDDEN, "recipient device required")
		}
		return nil
	})
	if err != nil {
		return nil, err
	}
	devices, err := s.recipientDevices(ctx, req.PeerId, "", peerDevices, true)
	if err != nil {
		return nil, err
	}
	if len(devices) != len(peerDevices) {
		return nil, reject(pb.ErrorCode_KEY_FORBIDDEN, "unavailable recipient bundle")
	}
	return &pb.CheckRecipientsResponse{}, nil
}

// Membership means eligible for a new envelope. The value is presence only.
func (s *Server) recipientDevices(ctx context.Context, user int64, after string, targets map[string]bool, refresh bool) (map[string]bool, error) {
	eligible := make(map[string]bool)
	var last string
	for id := range targets {
		last = max(last, id)
	}
	if last == "" {
		return eligible, nil
	}
	for {
		page, err := s.mqtt.ListDevices(ctx, &mqttpb.ListDevicesRequest{UserId: user, AfterDeviceId: after, Limit: 100, Refresh: refresh})
		if err != nil {
			return nil, err
		}
		var registered []string
		presence := make(map[string]bool)
		for _, row := range page.Devices {
			if row.Status == mqttpb.DeviceStatus_DEVICE_ACTIVE && targets[row.DeviceId] {
				registered = append(registered, row.DeviceId)
				presence[row.DeviceId] = row.Online
			}
		}
		if len(registered) != 0 {
			active, err := s.users.ListActiveSessionDevices(ctx, &userpb.ActiveSessionDevicesRequest{DeviceIds: registered})
			if err != nil {
				return nil, err
			}
			for _, id := range active.DeviceIds {
				if online, found := presence[id]; found {
					eligible[id] = online
				}
			}
		}
		if page.NextAfterDeviceId == "" || page.NextAfterDeviceId >= last {
			return eligible, nil
		}
		if page.NextAfterDeviceId <= after {
			return nil, fmt.Errorf("invalid MQTT device cursor")
		}
		after = page.NextAfterDeviceId
	}
}
