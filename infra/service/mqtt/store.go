package main

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"hash/fnv"
	"math"
	"strconv"
	"time"

	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	mqclient "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/model"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"google.golang.org/protobuf/proto"
)

type fault struct {
	code    pb.ErrorCode
	message string
}

func (e *fault) Error() string                       { return e.message }
func reject(code pb.ErrorCode, message string) error { return &fault{code, message} }

var errFenced = errors.New("MQTT runtime superseded by another process")

type databaseStore struct {
	orm   *db.ORM
	epoch int64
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

func (s *databaseStore) initialize(ctx context.Context) error {
	for _, statement := range schemaStatements {
		if _, err := s.orm.Raw(ctx, statement); err != nil {
			return err
		}
	}
	tx, err := s.orm.Begin(ctx)
	if err != nil {
		return err
	}
	committed := false
	defer func() {
		if !committed {
			rollback(tx)
		}
	}()
	var settings []model.Runtime
	if err = tx.Select(ctx, &settings, db.Query{Where: []db.Where{eq("id", "runtime")}, Limit: limit(1)}); err != nil {
		return err
	}
	if len(settings) == 0 {
		s.epoch = 1
		if _, err = tx.Insert(ctx, &model.Runtime{Id: "runtime", Epoch: 1, Partitions: int64(mqttclient.PresencePartitions)}); err != nil {
			return err
		}
		for p := uint32(0); p < mqttclient.PresencePartitions; p++ {
			if _, err = tx.Insert(ctx, &model.Shard{Id: int64(p)}); err != nil {
				return err
			}
		}
	} else {
		if settings[0].Partitions != int64(mqttclient.PresencePartitions) || settings[0].Epoch == math.MaxInt64 {
			return errors.New("incompatible MQTT runtime settings")
		}
		s.epoch = settings[0].Epoch + 1
		if _, err = tx.Update(ctx, &model.Runtime{}, db.Set{"epoch": s.epoch}, eq("id", "runtime")); err != nil {
			return err
		}
	}
	err = tx.Commit(ctx)
	committed = err == nil
	return err
}

func rollback(tx *db.Tx) {
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	_ = tx.Rollback(ctx)
}

func (s *databaseStore) transaction(ctx context.Context, fn func(*db.Tx) error) error {
	tx, err := s.orm.Begin(ctx)
	if err != nil {
		return err
	}
	committed := false
	defer func() {
		if !committed {
			rollback(tx)
		}
	}()
	var rows []model.Runtime
	if err = tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("id", "runtime")}, Limit: limit(1)}); err != nil {
		return err
	}
	if len(rows) != 1 || rows[0].Epoch != s.epoch {
		return errFenced
	}
	if err = fn(tx); err != nil {
		return err
	}
	err = tx.Commit(ctx)
	committed = err == nil
	return err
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
	err = s.transaction(ctx, func(tx *db.Tx) error {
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

func (s *databaseStore) authenticate(ctx context.Context, deviceID string, credentials mqttclient.ConnectCredentials, now time.Time) (device *model.Device, err error) {
	seconds, parseErr := strconv.ParseInt(credentials.Timestamp, 10, 64)
	if parseErr != nil || seconds < 0 || strconv.FormatInt(seconds, 10) != credentials.Timestamp || seconds < now.Unix()-300 || seconds > now.Unix()+300 || !mqttclient.NoncePattern.MatchString(credentials.Nonce) || len(credentials.Signature) != 64 {
		return nil, reject(pb.ErrorCode_MQTT_AUTH_FAILED, "invalid connection signature")
	}
	err = s.transaction(ctx, func(tx *db.Tx) error {
		var err error
		device, err = deviceByID(ctx, tx, deviceID)
		if err != nil {
			return err
		}
		if err = requireActive(device); err != nil {
			return err
		}
		key := base64.RawURLEncoding.EncodeToString(device.DeviceKey)
		want, err := mqttclient.SignConnect(deviceID, key, credentials.Nonce, credentials.Timestamp)
		if err != nil || !hmac.Equal([]byte(want), []byte(credentials.Signature)) {
			return reject(pb.ErrorCode_MQTT_AUTH_FAILED, "invalid connection signature")
		}
		nonceHash := sha256.Sum256([]byte(fmt.Sprintf("%s/%d/%s", deviceID, device.KeyVersion, credentials.Nonce)))
		id := hex.EncodeToString(nonceHash[:])
		var rows []model.Nonce
		if err = tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("id", id)}, Limit: limit(1)}); err != nil {
			return err
		}
		if len(rows) > 0 {
			if rows[0].ExpiresAt >= now.Unix() {
				return reject(pb.ErrorCode_MQTT_REPLAY, "connection signature already used")
			}
			if _, err = tx.Delete(ctx, &model.Nonce{}, eq("id", id)); err != nil {
				return err
			}
		}
		_, err = tx.Insert(ctx, &model.Nonce{Id: id, ExpiresAt: seconds + 300})
		return err
	})
	return
}

func eventContext(ctx context.Context) (context.Context, error) {
	if rpc.HeadersFromContext(ctx).ReqID != "" {
		return ctx, nil
	}
	id, err := randomHex("mqtt-")
	if err != nil {
		return nil, err
	}
	return rpc.WithHeaders(ctx, rpc.Headers{ReqID: id, FromService: "mqtt"}), nil
}

func transition(ctx context.Context, tx *db.Tx, d *model.Device, online bool, conn, node string, reason pb.PresenceReason) error {
	if d.PresenceVersion == math.MaxInt64 {
		return errors.New("device presence version exhausted")
	}
	ctx, err := eventContext(ctx)
	if err != nil {
		return err
	}
	h := fnv.New32a()
	_, _ = h.Write([]byte(d.DeviceId))
	shardID := h.Sum32() % mqttclient.PresencePartitions
	var shards []model.Shard
	if err = tx.Select(ctx, &shards, db.Query{Where: []db.Where{eq("id", int64(shardID))}, Limit: limit(1)}); err != nil {
		return err
	}
	if len(shards) != 1 || shards[0].Sequence == math.MaxInt64 {
		return errors.New("invalid presence shard sequence")
	}
	sequence := shards[0].Sequence + 1
	id, err := randomHex("mqtt.")
	if err != nil {
		return err
	}
	now := time.Now().UnixMilli()
	kind := pb.PresenceType_DEVICE_OFFLINE
	if online {
		kind = pb.PresenceType_DEVICE_ONLINE
	}
	event := &pb.DevicePresenceEvent{EventId: id, EventType: kind, UserId: d.UserId, DeviceId: d.DeviceId, ConnectionId: conn, NodeId: node, PresenceVersion: d.PresenceVersion + 1, ShardId: shardID, ShardSeq: sequence, OccurredAtMs: now, Reason: reason}
	payload, err := proto.Marshal(event)
	if err != nil {
		return err
	}
	msg := &mqpb.Message{EventId: id, Topic: mqttclient.PresenceTopic, PartitionKey: d.DeviceId, EventType: kind.String(), SchemaVersion: 1, Payload: payload, CreatedAtMs: now, Headers: mqclient.CaptureHeaders(ctx)}
	data, err := proto.Marshal(msg)
	if err != nil {
		return err
	}
	if _, err = tx.Insert(ctx, &model.Outbox{EventId: id, ShardId: int64(shardID), ShardSeq: sequence, Message: data}); err != nil {
		return err
	}
	if _, err = tx.Update(ctx, &model.Shard{}, db.Set{"sequence": sequence}, eq("id", int64(shardID))); err != nil {
		return err
	}
	d.Online, d.ConnectionId, d.NodeId = online, conn, node
	d.PresenceVersion++
	d.UpdatedAtMs, d.LastSeenAtMs = now, now
	_, err = tx.Update(ctx, &model.Device{}, db.Set{"online": online, "connection_id": conn, "node_id": node, "presence_version": d.PresenceVersion, "updated_at_ms": now, "last_seen_at_ms": now}, eq("device_id", d.DeviceId))
	return err
}

func (s *databaseStore) online(ctx context.Context, id string, keyVersion int64, conn, node string) (device *model.Device, err error) {
	err = s.transaction(ctx, func(tx *db.Tx) error {
		var err error
		device, err = deviceByID(ctx, tx, id)
		if err != nil {
			return err
		}
		if err = requireActive(device); err != nil {
			return err
		}
		if device.KeyVersion != keyVersion {
			return reject(pb.ErrorCode_MQTT_DEVICE_INACTIVE, "device credential changed during connection")
		}
		reason := pb.PresenceReason_CONNECTED
		if device.Online {
			reason = pb.PresenceReason_REPLACED
		}
		return transition(ctx, tx, device, true, conn, node, reason)
	})
	return
}

func (s *databaseStore) offline(ctx context.Context, id, conn string, reason pb.PresenceReason) error {
	return s.transaction(ctx, func(tx *db.Tx) error {
		d, err := deviceByID(ctx, tx, id)
		if err != nil {
			return err
		}
		if !d.Online || d.ConnectionId != conn {
			return nil
		}
		return transition(ctx, tx, d, false, d.ConnectionId, d.NodeId, reason)
	})
}

func (s *databaseStore) changeStatus(ctx context.Context, userID int64, id string, status pb.DeviceStatus) (device *model.Device, err error) {
	err = s.transaction(ctx, func(tx *db.Tx) error {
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
			reason := pb.PresenceReason_REVOKED
			if status == pb.DeviceStatus_DEVICE_UNREGISTERED {
				reason = pb.PresenceReason_UNREGISTERED
			}
			return transition(ctx, tx, device, false, device.ConnectionId, device.NodeId, reason)
		}
		return nil
	})
	return
}

func (s *databaseStore) reconcile(ctx context.Context, reason pb.PresenceReason) error {
	for {
		count := 0
		err := s.transaction(ctx, func(tx *db.Tx) error {
			var rows []model.Device
			if err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("online", true)}, Order: []db.Order{{Column: "device_id"}}, Limit: limit(32)}); err != nil {
				return err
			}
			count = len(rows)
			for i := range rows {
				d := &rows[i]
				if err := transition(ctx, tx, d, false, d.ConnectionId, d.NodeId, reason); err != nil {
					return err
				}
			}
			return nil
		})
		if err != nil || count == 0 {
			return err
		}
	}
}

func (s *databaseStore) list(ctx context.Context, userID int64, after string, count uint32) (rows []model.Device, err error) {
	err = s.transaction(ctx, func(tx *db.Tx) error {
		return tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("user_id", userID), {Column: "device_id", Comparison: db.Greater, Value: after}}, Order: []db.Order{{Column: "device_id"}}, Limit: limit(count)})
	})
	return
}

func (s *databaseStore) pending(ctx context.Context, shard uint32) (out *model.Outbox, err error) {
	err = s.transaction(ctx, func(tx *db.Tx) error {
		var rows []model.Outbox
		if err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("shard_id", int64(shard)), eq("published", false)}, Order: []db.Order{{Column: "shard_seq"}}, Limit: limit(1)}); err != nil {
			return err
		}
		if len(rows) > 0 {
			out = &rows[0]
		}
		return nil
	})
	return
}

func (s *databaseStore) acknowledge(ctx context.Context, eventID string) error {
	return s.transaction(ctx, func(tx *db.Tx) error {
		_, err := tx.Update(ctx, &model.Outbox{}, db.Set{"published": true}, eq("event_id", eventID))
		return err
	})
}

func (s *databaseStore) cleanupNonces(ctx context.Context) error {
	return s.transaction(ctx, func(tx *db.Tx) error {
		_, err := tx.Delete(ctx, &model.Nonce{}, db.Where{Column: "expires_at", Comparison: db.Less, Value: time.Now().Unix()})
		return err
	})
}

var schemaStatements = []string{
	`CREATE TABLE IF NOT EXISTS mqtt_devices (device_id TEXT PRIMARY KEY, user_id INTEGER NOT NULL, device_key BLOB NOT NULL, status INTEGER NOT NULL, key_version INTEGER NOT NULL, registration_id TEXT NOT NULL, connection_id TEXT NOT NULL, node_id TEXT NOT NULL, online BOOLEAN NOT NULL, presence_version INTEGER NOT NULL, created_at_ms INTEGER NOT NULL, updated_at_ms INTEGER NOT NULL, last_seen_at_ms INTEGER NOT NULL)`,
	`CREATE UNIQUE INDEX IF NOT EXISTS mqtt_device_registration ON mqtt_devices(user_id, registration_id)`,
	`CREATE INDEX IF NOT EXISTS mqtt_device_user ON mqtt_devices(user_id)`,
	`CREATE INDEX IF NOT EXISTS mqtt_device_online ON mqtt_devices(online)`,
	`CREATE TABLE IF NOT EXISTS mqtt_nonces (id TEXT PRIMARY KEY, expires_at INTEGER NOT NULL)`,
	`CREATE INDEX IF NOT EXISTS mqtt_nonce_expiry ON mqtt_nonces(expires_at)`,
	`CREATE TABLE IF NOT EXISTS mqtt_runtime (id TEXT PRIMARY KEY, epoch INTEGER NOT NULL, partitions INTEGER NOT NULL)`,
	`CREATE TABLE IF NOT EXISTS mqtt_presence_shards (id INTEGER PRIMARY KEY, sequence INTEGER NOT NULL)`,
	`CREATE TABLE IF NOT EXISTS mqtt_presence_outbox (event_id TEXT PRIMARY KEY, shard_id INTEGER NOT NULL, shard_seq INTEGER NOT NULL, message BLOB NOT NULL, published BOOLEAN NOT NULL)`,
	`CREATE UNIQUE INDEX IF NOT EXISTS mqtt_outbox_sequence ON mqtt_presence_outbox(shard_id, shard_seq)`,
	`CREATE INDEX IF NOT EXISTS mqtt_outbox_pending ON mqtt_presence_outbox(shard_id, published, shard_seq)`,
}
