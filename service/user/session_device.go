package user

import (
	"context"
	"fmt"
	"log/slog"
	"regexp"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/rpc"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	mqttpb "github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/nyan233/airim/service/user/client/model"
	"github.com/nyan233/airim/service/user/client/pb"
)

var deviceInstancePattern = regexp.MustCompile("^[A-Za-z0-9][A-Za-z0-9_.-]{7,99}$")

func inspectBinding(ctx context.Context, tx *db.Tx, tokenHash string) (string, error) {
	var devices []model.SessionDevice
	err := tx.Select(ctx, &devices, db.Query{Where: []db.Where{equals("token_hash", tokenHash)}, Limit: limitOne()})
	if err != nil || len(devices) == 0 {
		return "", err
	}
	return devices[0].DeviceId, nil
}

func (s *Server) InspectSession(ctx context.Context, req *pb.InspectSessionRequest) (*pb.InspectSessionResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "internal method")
	}
	token := strings.TrimSpace(req.GetSessionToken())
	result := &pb.InspectSessionResponse{}
	err := s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		session, err := activeSession(ctx, tx, token, s.now().Unix())
		if err != nil {
			return err
		}
		result.UserId = session.UserId
		result.DeviceId, err = inspectBinding(ctx, tx, session.TokenHash)
		return err
	})
	return result, err
}

func activeSession(ctx context.Context, tx *db.Tx, token string, now int64) (*model.Session, error) {
	if token == "" {
		return nil, ErrUnauthenticated
	}
	return activeSessionHash(ctx, tx, hashSessionToken(token), now)
}

func activeSessionHash(ctx context.Context, tx *db.Tx, digest string, now int64) (*model.Session, error) {
	var sessions []model.Session
	err := tx.Select(ctx, &sessions, db.Query{Where: []db.Where{equals("token_hash", digest)}, Limit: limitOne()})
	if err != nil {
		return nil, err
	}
	if len(sessions) == 0 || sessions[0].ExpiresAt <= now {
		return nil, ErrUnauthenticated
	}
	if err := requireActiveAccount(ctx, tx, sessions[0].UserId); err != nil {
		return nil, err
	}
	return &sessions[0], nil
}

// ListActiveSessionDevices filters candidate MQTT targets by login lifetime.
func (s *Server) ListActiveSessionDevices(ctx context.Context, req *pb.ActiveSessionDevicesRequest) (*pb.ActiveSessionDevicesResponse, error) {
	if rpc.HeadersFromContext(ctx).FromService == "gateway" {
		return nil, reject(pb.ErrorCode_USER_FORBIDDEN, "internal method")
	}
	if len(req.GetDeviceIds()) > 100 {
		return nil, ErrInvalidArgument
	}
	for _, id := range req.GetDeviceIds() {
		if !mqtt.DeviceIDPattern.MatchString(id) {
			return nil, ErrInvalidArgument
		}
	}
	result := &pb.ActiveSessionDevicesResponse{}
	if len(req.GetDeviceIds()) == 0 {
		return result, nil
	}
	columns := []string{"device_id"}
	if req.IncludeExpiry {
		columns = append(columns, "expires_at")
		result.ExpiresAt = make(map[string]int64)
	}
	var rows []model.SessionDevice
	err := s.orm.Select(ctx, &rows, db.Query{
		Columns: columns, Distinct: true,
		Where: []db.Where{db.In("device_id", req.DeviceIds),
			{Column: "expires_at", Comparison: db.Greater, Value: s.now().Unix()}},
	})
	if err != nil {
		return nil, err
	}
	active := make(map[string]bool, len(rows))
	for _, row := range rows {
		active[row.DeviceId] = true
		if req.IncludeExpiry {
			result.ExpiresAt[row.DeviceId] = max(result.ExpiresAt[row.DeviceId], row.ExpiresAt)
		}
	}
	for _, id := range req.DeviceIds {
		if active[id] {
			result.DeviceIds = append(result.DeviceIds, id)
		}
	}
	return result, nil
}

// RefreshSession rotates the token atomically and preserves the MQTT device.
func (s *Server) RefreshSession(ctx context.Context, req *pb.RefreshSessionRequest) (*pb.AuthResponse, error) {
	// Resolve the binding before issuing a new ID. Revalidate under the write
	// transaction so logout or a competing refresh cannot resurrect a session.
	previous := sessionDigest(ctx, req.GetSessionToken())
	if previous == "" {
		return nil, ErrUnauthenticated
	}
	now := s.now().Unix()
	var owner int64
	var deviceID string
	err := s.orm.Transact(ctx, true, func(tx *db.Tx) error {
		old, err := activeSessionHash(ctx, tx, previous, now)
		if err != nil {
			return err
		}
		owner = old.UserId
		deviceID, err = inspectBinding(ctx, tx, old.TokenHash)
		return err
	})
	if err != nil {
		return nil, err
	}
	token, err := s.newSessionToken(ctx, owner, deviceID)
	if err != nil {
		return nil, err
	}
	expires := now + int64(s.config.sessionTTL.Seconds())
	response := &pb.AuthResponse{ContactIssuer: s.contactIssuer, SessionToken: token, ExpiresAt: expires}
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		old, err := activeSessionHash(ctx, tx, previous, s.now().Unix())
		if err != nil {
			return err
		}
		currentDevice, err := inspectBinding(ctx, tx, old.TokenHash)
		if err != nil {
			return err
		}
		if old.UserId != owner || currentDevice != deviceID {
			return ErrUnauthenticated
		}
		var users []model.User
		err = tx.Select(ctx, &users, db.Query{Where: []db.Where{equals("id", old.UserId)}, Limit: limitOne()})
		if err != nil {
			return err
		}
		if len(users) == 0 {
			return ErrUnauthenticated
		}
		if err := fenceSessionIssuance(ctx, tx, old.UserId); err != nil {
			return err
		}
		// DEL is idempotent across retries. A failed commit can end a login
		// early but must never leave a rotated credential usable.
		if err := s.revokeSession(ctx, old.TokenHash); err != nil {
			return err
		}
		if err := removeSession(ctx, tx, old.TokenHash); err != nil {
			return err
		}
		session := &model.Session{TokenHash: hashSessionToken(token), UserId: old.UserId, CreatedAt: now, ExpiresAt: expires}
		if err := insertBoundSession(ctx, tx, session, deviceID); err != nil {
			return err
		}
		response.DeviceId, response.Profile = deviceID, s.toProfile(&users[0])
		if deviceID != "" {
			response.MqttUrl = s.mqttURL
		}
		return nil
	})
	if err != nil {
		s.discardSession(ctx, token)
		return nil, err
	}
	s.sessionsIssued.Add(1)
	return response, nil
}

func insertBoundSession(ctx context.Context, tx *db.Tx, session *model.Session, deviceID string) error {
	if _, err := tx.Insert(ctx, session); err != nil || deviceID == "" {
		return err
	}
	_, err := tx.Insert(ctx, &model.SessionDevice{TokenHash: session.TokenHash, DeviceId: deviceID, ExpiresAt: session.ExpiresAt})
	return err
}

func removeSession(ctx context.Context, tx *db.Tx, tokenHash string) error {
	if _, err := tx.Delete(ctx, &model.SessionDevice{}, equals("token_hash", tokenHash)); err != nil {
		return err
	}
	_, err := tx.Delete(ctx, &model.Session{}, equals("token_hash", tokenHash))
	return err
}

func (s *Server) registerDevice(ctx context.Context, userID int64, instanceID string) (*mqttpb.RegisterResponse, error) {
	if s.mqttURL == "" {
		return nil, fmt.Errorf("%w: device login requires a configured MQTT URL", ErrInvalidArgument)
	}
	return s.mqtt.Register(ctx, &mqttpb.RegisterRequest{UserId: userID, RegistrationId: instanceID})
}

func validateDeviceInstance(id string) error {
	if id != "" && !deviceInstancePattern.MatchString(id) {
		return fmt.Errorf("%w: invalid device_instance_id", ErrInvalidArgument)
	}
	return nil
}

// Capture the connection generation before rechecking logins. Replacements
// after this point cannot be closed by the delayed logout callback.
func (s *Server) disconnectInactive(uid int64, device string) {
	if s.mqtt == nil {
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	online := true
	query := &mqttpb.ListDevicesRequest{UserId: uid, Online: &online, Limit: 100, Refresh: true}
	for {
		page, err := s.mqtt.ListDevices(ctx, query)
		if err != nil {
			slog.Warn("lookup connections on logout", "error", err)
			return
		}
		var ids []string
		refs := make(map[string]string)
		for _, d := range page.Devices {
			if d.Online && d.ConnectionId != "" && (device == "" || device == d.DeviceId) {
				ids = append(ids, d.DeviceId)
				refs[d.DeviceId] = d.ConnectionId
			}
		}
		active, err := s.ListActiveSessionDevices(ctx, &pb.ActiveSessionDevicesRequest{DeviceIds: ids})
		if err != nil {
			slog.Warn("recheck logins on logout", "error", err)
			return
		}
		for _, id := range active.DeviceIds {
			delete(refs, id)
		}
		for id, ref := range refs {
			if _, err := s.mqtt.DisconnectDevice(ctx, &mqttpb.DeviceRequest{UserId: uid, DeviceId: id, ConnectionId: ref}); err != nil {
				slog.Warn("disconnect on logout", "error", err)
			}
		}
		if page.NextAfterDeviceId == "" || (device != "" && len(ids) > 0) {
			return
		}
		query.AfterDeviceId = page.NextAfterDeviceId
	}
}
