package main

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"log/slog"
	"math"
	"strconv"
	"time"

	db "github.com/nyan233/airim/infra/database"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/model"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"github.com/valkey-io/valkey-go"
)

type fault struct {
	code    pb.ErrorCode
	message string
}

func (e *fault) Error() string                       { return e.message }
func reject(code pb.ErrorCode, message string) error { return &fault{code, message} }

type databaseStore struct {
	orm    *db.ORM
	nodeID string
	cache  valkey.Client
}
type selector interface {
	Select(context.Context, any, db.Query) error
}

func limit(n uint32) *uint32 { return &n }
func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

func randomHex(prefix string) (string, error) {
	var value [16]byte
	if _, err := rand.Read(value[:]); err != nil {
		return "", err
	}
	return prefix + hex.EncodeToString(value[:]), nil
}

func deviceByID(ctx context.Context, q selector, id string) (*model.Device, error) {
	var rows []model.Device
	if err := q.Select(ctx, &rows, db.Query{Where: []db.Where{eq("device_id", id)}, Limit: limit(1)}); err != nil {
		return nil, err
	}
	if len(rows) == 0 {
		return nil, reject(pb.ErrorCode_MQTT_NOT_FOUND, "device not found")
	}
	return &rows[0], nil
}

func requireOwner(d *model.Device, userID int64) error {
	if d.UserId != userID {
		return reject(pb.ErrorCode_MQTT_FORBIDDEN, "device does not belong to user")
	}
	return nil
}
func requireActive(d *model.Device) error {
	if d.Status != int32(pb.DeviceStatus_DEVICE_ACTIVE) || len(d.DeviceKey) != 32 {
		return reject(pb.ErrorCode_MQTT_DEVICE_INACTIVE, "device credential inactive")
	}
	return nil
}

func (s *databaseStore) register(ctx context.Context, userID int64, registrationID string) (device *model.Device, err error) {
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		var rows []model.Device
		if err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("user_id", userID), eq("registration_id", registrationID)}, Limit: limit(1)}); err != nil {
			return err
		}
		if len(rows) > 0 {
			device = &rows[0]
			return requireActive(device)
		}
		id, err := randomHex("d_")
		if err != nil {
			return err
		}
		key := make([]byte, 32)
		if _, err = rand.Read(key); err != nil {
			return err
		}
		now := time.Now().UnixMilli()
		device = &model.Device{DeviceId: id, UserId: userID, DeviceKey: key, KeyVersion: 1, Status: int32(pb.DeviceStatus_DEVICE_ACTIVE), RegistrationId: registrationID, CreatedAtMs: now, UpdatedAtMs: now}
		_, err = tx.Insert(ctx, device)
		return err
	})
	return
}

const connectSkewSeconds = int64(mqttclient.SignatureWindow / time.Second)

func (s *databaseStore) authenticate(ctx context.Context, deviceID string, credentials mqttclient.ConnectCredentials, now time.Time) (*model.Device, error) {
	seconds, parseErr := strconv.ParseInt(credentials.Timestamp, 10, 64)
	if parseErr != nil || seconds < 0 || strconv.FormatInt(seconds, 10) != credentials.Timestamp ||
		seconds < now.Unix()-connectSkewSeconds || seconds > now.Unix()+connectSkewSeconds ||
		!mqttclient.NoncePattern.MatchString(credentials.Nonce) || len(credentials.Signature) != 64 {
		return nil, reject(pb.ErrorCode_MQTT_AUTH_FAILED, "invalid connection signature")
	}
	device, err := deviceByID(ctx, s.orm, deviceID)
	if err != nil {
		return nil, err
	}
	if err = requireActive(device); err != nil {
		return nil, err
	}
	key := base64.RawURLEncoding.EncodeToString(device.DeviceKey)
	want, err := mqttclient.SignConnect(deviceID, key, credentials.Nonce, credentials.Timestamp)
	if err != nil || !hmac.Equal([]byte(want), []byte(credentials.Signature)) {
		return nil, reject(pb.ErrorCode_MQTT_AUTH_FAILED, "invalid connection signature")
	}
	if err = s.claimNonce(ctx, device, credentials.Nonce, seconds); err != nil {
		return nil, err
	}
	return device, nil
}

func (s *databaseStore) claimNonce(ctx context.Context, device *model.Device, nonce string, timestamp int64) error {
	if s.cache == nil {
		return reject(pb.ErrorCode_MQTT_BUSY, "MQTT replay protection unavailable")
	}
	// The timestamp check accepts the entire last second of the window.
	expiresAt := timestamp + connectSkewSeconds + 1
	key := fmt.Sprintf("airim:mqtt:nonce:%s:%d:%s", device.DeviceId, device.KeyVersion, nonce)
	ctx, cancel := context.WithTimeout(ctx, cacheTimeout)
	defer cancel()
	err := s.cache.Do(ctx, s.cache.B().Set().Key(key).Value("1").Nx().ExatTimestamp(expiresAt).Build()).Error()
	if valkey.IsValkeyNil(err) {
		return reject(pb.ErrorCode_MQTT_REPLAY, "connection signature already used")
	}
	if err != nil {
		slog.Warn("MQTT nonce reservation failed", "error", err)
		return reject(pb.ErrorCode_MQTT_BUSY, "MQTT replay protection unavailable")
	}
	// A slow lookup can leave EXAT in the past even when SET returns OK.
	if time.Now().Unix() >= expiresAt {
		return reject(pb.ErrorCode_MQTT_AUTH_FAILED, "invalid connection signature")
	}
	return nil
}

// One device row is the sole authority for the current socket. Keep the
// original node and connection on disconnect to identify late callbacks.
func transition(ctx context.Context, tx *db.Tx, d *model.Device, online bool, conn, node string) error {
	if d.PresenceVersion == math.MaxInt64 {
		return errors.New("device presence version exhausted")
	}
	now := time.Now().UnixMilli()
	d.Online, d.ConnectionId, d.NodeId = online, conn, node
	d.PresenceVersion++
	d.UpdatedAtMs, d.LastSeenAtMs = now, now
	_, err := tx.Update(ctx, &model.Device{}, db.Set{"online": online, "connection_id": conn, "node_id": node, "presence_version": d.PresenceVersion, "updated_at_ms": now, "last_seen_at_ms": now}, eq("device_id", d.DeviceId))
	return err
}

func (s *databaseStore) online(ctx context.Context, id string, keyVersion int64, conn string) (previous *pb.ConnectionRef, err error) {
	var d *model.Device
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		previous = nil // a retried transaction may see a different owner
		var err error
		d, err = deviceByID(ctx, tx, id)
		if err != nil {
			return err
		}
		if err = requireActive(d); err != nil {
			return err
		}
		if d.KeyVersion != keyVersion {
			return reject(pb.ErrorCode_MQTT_DEVICE_INACTIVE, "device credential changed during connection")
		}
		if d.Online && d.NodeId != s.nodeID {
			previous = connectionRef(d)
		}
		return transition(ctx, tx, d, true, conn, s.nodeID)
	})
	if err == nil {
		s.cacheDevice(d)
	}
	return
}

// Never mark a newer connection offline, even on a retry after a concurrent
// takeover. Refresh stale cached data with the committed generation.
func (s *databaseStore) offline(ctx context.Context, ref *pb.ConnectionRef) (*model.Device, error) {
	var d *model.Device
	err := s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		var err error
		d, err = deviceByID(ctx, tx, ref.DeviceId)
		if err != nil {
			return err
		}
		if !d.Online || d.NodeId != ref.NodeId || d.ConnectionId != ref.ConnectionId {
			return nil
		}
		return transition(ctx, tx, d, false, d.ConnectionId, d.NodeId)
	})
	if err == nil {
		s.cacheDevice(d)
	}
	return d, err
}

func (s *databaseStore) disconnect(ctx context.Context, req *pb.DeviceRequest) (*model.Device, error) {
	var d *model.Device
	err := s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		var err error
		d, err = deviceByID(ctx, tx, req.DeviceId)
		if err != nil {
			return err
		}
		if err = requireOwner(d, req.UserId); err != nil {
			return err
		}
		if req.ConnectionId != "" && req.ConnectionId != d.ConnectionId {
			return reject(pb.ErrorCode_MQTT_VERSION_CONFLICT, "connection generation changed")
		}
		if !d.Online {
			return nil
		}
		return transition(ctx, tx, d, false, d.ConnectionId, d.NodeId)
	})

	return d, err
}

func (s *databaseStore) changeStatus(ctx context.Context, userID int64, id string, status pb.DeviceStatus) (device *model.Device, err error) {
	err = s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		var err error
		device, err = deviceByID(ctx, tx, id)
		if err != nil {
			return err
		}
		if err = requireOwner(device, userID); err != nil {
			return err
		}
		if device.Status == int32(pb.DeviceStatus_DEVICE_UNREGISTERED) {
			return nil
		}
		if device.Status != int32(status) {
			if device.KeyVersion == math.MaxInt64 {
				return errors.New("device key version exhausted")
			}
			device.Status = int32(status)
			device.DeviceKey = nil
			device.KeyVersion++
			device.UpdatedAtMs = time.Now().UnixMilli()
			if _, err = tx.Update(ctx, &model.Device{}, db.Set{"status": device.Status, "device_key": []byte{}, "key_version": device.KeyVersion, "updated_at_ms": device.UpdatedAtMs}, eq("device_id", id)); err != nil {
				return err
			}
		}
		if device.Online {
			return transition(ctx, tx, device, false, device.ConnectionId, device.NodeId)
		}
		return nil
	})
	return
}

var schemaStatements = []string{
	`CREATE TABLE IF NOT EXISTS mqtt_devices (device_id TEXT PRIMARY KEY, user_id INTEGER NOT NULL, device_key BLOB NOT NULL, status INTEGER NOT NULL, key_version INTEGER NOT NULL, registration_id TEXT NOT NULL, connection_id TEXT NOT NULL, node_id TEXT NOT NULL, online BOOLEAN NOT NULL, presence_version INTEGER NOT NULL, created_at_ms INTEGER NOT NULL, updated_at_ms INTEGER NOT NULL, last_seen_at_ms INTEGER NOT NULL)`,
	`CREATE UNIQUE INDEX IF NOT EXISTS mqtt_device_registration ON mqtt_devices(user_id, registration_id)`,
	`CREATE INDEX IF NOT EXISTS mqtt_device_user ON mqtt_devices(user_id)`,
}
