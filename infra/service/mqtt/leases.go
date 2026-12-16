package main

import (
	"context"
	"errors"
	"log/slog"
	"math"
	"strconv"
	"strings"
	"time"

	db "github.com/nyan233/airim/infra/service/database/client"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/model"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	ns "github.com/nyan233/airim/infra/service/nameserver/client"
	nspb "github.com/nyan233/airim/infra/service/nameserver/client/pb"
)

const (
	nodePrefix      = "node/"
	publisherPrefix = "publisher/"
	leaseTTL        = 12 * time.Second
	heartbeat       = 2 * time.Second
)

// The runtime counter allocates unique incarnations. Only the lease for the
// same node ID can fence this process. A slot restart takes it over at once.
func (s *databaseStore) initialize(ctx context.Context) error {
	if err := s.orm.Migrate(ctx, schemaStatements...); err != nil {
		return err
	}
	return s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		settings, err := db.First[model.Runtime](ctx, tx, eq("id", "runtime"))
		if err != nil {
			return err
		}
		if settings == nil {
			settings = &model.Runtime{Id: "runtime", Epoch: 1, Partitions: int64(mqtt.PresencePartitions)}
			if _, err = tx.Insert(ctx, settings); err != nil {
				return err
			}
			for p := int64(0); p < settings.Partitions; p++ {
				if _, err = tx.Insert(ctx, &model.Shard{Id: p}); err != nil {
					return err
				}
			}
		} else {
			if settings.Partitions != int64(mqtt.PresencePartitions) || settings.Epoch == math.MaxInt64 {
				return errors.New("incompatible MQTT runtime settings")
			}
			// A pre-cluster database has a runtime and no leases. Give its
			// single owner an expired lease so the normal reaper can clean
			// it up even if the Swarm slot now has a different name.
			existing, err := db.First[model.Lease](ctx, tx)
			if err != nil {
				return err
			}
			if existing == nil {
				legacy, err := db.First[model.Device](ctx, tx, eq("online", true))
				if err != nil {
					return err
				}
				if legacy != nil && legacy.NodeId != s.nodeID {
					if _, err = tx.Insert(ctx, &model.Lease{Id: nodePrefix + legacy.NodeId, Owner: strconv.FormatInt(settings.Epoch, 10)}); err != nil {
						return err
					}
				}
			}
			settings.Epoch++
			if _, err = tx.Update(ctx, &model.Runtime{}, db.Set{"epoch": settings.Epoch}, eq("id", "runtime")); err != nil {
				return err
			}
		}
		previous, err := lease(ctx, tx, nodePrefix+s.nodeID)
		if err != nil {
			return err
		}
		if previous != nil {
			// Replacing this incarnation fences all its in-flight shard claims.
			if err := releasePublishers(ctx, tx, previous); err != nil {
				return err
			}
		}
		s.owner = strconv.FormatInt(settings.Epoch, 10)
		return putLease(ctx, tx, nodePrefix+s.nodeID, s.owner, previous)
	})
}

func lease(ctx context.Context, tx *db.Tx, id string) (*model.Lease, error) {
	return db.First[model.Lease](ctx, tx, eq("id", id))
}

func putLease(ctx context.Context, tx *db.Tx, id, owner string, current *model.Lease) error {
	var err error
	until := time.Now().Add(leaseTTL).UnixMilli()
	if current == nil {
		_, err = tx.Insert(ctx, &model.Lease{Id: id, Owner: owner, ExpiresAtMs: until})
	} else {
		_, err = tx.Update(ctx, &model.Lease{}, db.Set{"owner": owner, "expires_at_ms": until}, eq("id", id))
	}
	return err
}

func (s *databaseStore) checked(ctx context.Context, readOnly bool, fn func(*db.Tx) error) error {
	return s.orm.Transact(ctx, readOnly, func(tx *db.Tx) error {
		l, err := lease(ctx, tx, nodePrefix+s.nodeID)
		if err != nil {
			return err
		}
		if l == nil || l.Owner != s.owner || l.ExpiresAtMs <= time.Now().UnixMilli() {
			return errFenced
		}
		return fn(tx)
	})
}

func (s *databaseStore) transaction(ctx context.Context, fn func(*db.Tx) error) error {
	return s.checked(ctx, false, fn)
}

func (s *databaseStore) read(ctx context.Context, fn func(*db.Tx) error) error {
	return s.checked(ctx, true, fn)
}

// Hold one lease per non-empty shard until MQ acknowledges its head. A
// crashed worker leaves that same event (and event ID) for the next owner.
func publisherKey(shard int64) string { return publisherPrefix + strconv.FormatInt(shard, 10) }

func (s *databaseStore) renew(ctx context.Context) error {
	return s.transaction(ctx, func(tx *db.Tx) error {
		_, err := tx.Update(ctx, &model.Lease{}, db.Set{"expires_at_ms": time.Now().Add(leaseTTL).UnixMilli()}, eq("id", nodePrefix+s.nodeID), eq("owner", s.owner))
		return err
	})
}

func releasePublishers(ctx context.Context, tx *db.Tx, l *model.Lease) error {
	_, err := tx.Delete(ctx, &model.Lease{}, eq("owner", l.Owner), db.Where{Column: "id", Comparison: db.NotEqual, Value: l.Id})
	return err
}

func (s *databaseStore) release(ctx context.Context) error {
	return s.orm.Transact(ctx, false, func(tx *db.Tx) error {
		l, err := lease(ctx, tx, nodePrefix+s.nodeID)
		if err != nil || l == nil || l.Owner != s.owner {
			return err
		}
		if _, err = tx.Update(ctx, &model.Lease{}, db.Set{"expires_at_ms": int64(0)}, eq("id", l.Id)); err != nil {
			return err
		}
		return releasePublishers(ctx, tx, l)
	})
}

// Check expiry in the same transaction as every batch. A newly claimed
// slot or a device that has moved to another node must never be cleared.
func (s *databaseStore) reconcile(ctx context.Context, node string, reason pb.PresenceReason) error {
	for {
		more := false
		err := s.transaction(ctx, func(tx *db.Tx) error {
			more = false
			if node != s.nodeID {
				l, err := lease(ctx, tx, nodePrefix+node)
				if err != nil || l == nil || l.ExpiresAtMs > time.Now().UnixMilli() {
					return err
				}
			}
			var rows []model.Device
			if err := tx.Select(ctx, &rows, db.Query{Where: []db.Where{eq("node_id", node), eq("online", true)}, Limit: limit(32)}); err != nil {
				return err
			}
			for i := range rows {
				d := &rows[i]
				if err := transition(ctx, tx, d, false, d.ConnectionId, d.NodeId, reason); err != nil {
					return err
				}
			}
			more = len(rows) == 32
			if node == s.nodeID && more {
				// Large restarts may need several batches before the heartbeat starts.
				_, err := tx.Update(ctx, &model.Lease{}, db.Set{"expires_at_ms": time.Now().Add(leaseTTL).UnixMilli()}, eq("id", nodePrefix+node), eq("owner", s.owner))
				return err
			}
			return nil
		})
		if err != nil || !more {
			return err
		}
	}
}

func (s *Server) maintainLeases(ctx context.Context) {
	tick := time.NewTicker(heartbeat)
	defer tick.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
		}
		poll, cancel := context.WithTimeout(ctx, 5*time.Second)
		err := s.store.renew(poll)
		cancel()
		if err != nil {
			if ctx.Err() == nil {
				s.mu.Lock()
				s.failLocked(err)
				s.mu.Unlock()
			}
			return
		}
		poll, cancel = context.WithTimeout(ctx, heartbeat)
		if err = s.pruneConnections(poll); err != nil && ctx.Err() == nil {
			slog.Warn("mqtt connection reconciliation", "error", err)
		}
		if err = s.store.reap(poll); err != nil && ctx.Err() == nil {
			slog.Warn("mqtt lease cleanup", "error", err)
		}
		cancel()
	}
}

// Remote takeovers, revocations and admin disconnects invalidate the database
// route immediately. Close their sockets too, even if the peer crashed.
func (s *Server) pruneConnections(ctx context.Context) error {
	s.mu.Lock()
	stale := make(map[string]*wsConn, len(s.active))
	for id, w := range s.active {
		stale[id] = w
	}
	s.mu.Unlock()
	if len(stale) == 0 {
		return nil
	}
	err := s.store.read(ctx, func(tx *db.Tx) error {
		after := ""
		for {
			var rows []model.Device
			err := tx.Select(ctx, &rows, db.Query{Columns: []string{"device_id", "connection_id"}, Where: []db.Where{eq("node_id", s.nodeID), eq("online", true), {Column: "device_id", Comparison: db.Greater, Value: after}}, Order: []db.Order{{Column: "device_id"}}, Limit: limit(256)})
			if err != nil {
				return err
			}
			for _, row := range rows {
				if w := stale[row.DeviceId]; w != nil && w.connectionID == row.ConnectionId {
					delete(stale, row.DeviceId)
				}
				after = row.DeviceId
			}
			if len(rows) < 256 {
				return nil
			}
		}
	})
	if err != nil {
		return err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	for id, w := range stale {
		if s.active[id] == w && s.pending[id] == nil {
			s.dropLocked(w)
		}
	}
	return nil
}

func (s *databaseStore) reap(ctx context.Context) error {
	var expired []model.Lease
	now := time.Now().UnixMilli()
	if err := s.orm.Select(ctx, &expired, db.Query{
		Where: []db.Where{{Column: "expires_at_ms", Comparison: db.LessOrEqual, Value: now}},
		Limit: limit(mqtt.PresencePartitions + 32),
	}); err != nil || len(expired) == 0 {
		return err
	}
	names := ns.NewClient("")
	nodes, err := names.Discover(ctx, &nspb.DiscoverRequest{Service: ServiceName})
	if err != nil {
		return err
	}
	for _, l := range expired {
		node, ok := strings.CutPrefix(l.Id, nodePrefix)
		if !ok || node == s.nodeID {
			continue
		}
		if err := s.reconcile(ctx, node, pb.PresenceReason_NODE_RESTART); err != nil {
			return err
		}
		for _, n := range nodes.Nodes {
			if n.NodeId != node {
				continue
			}
			// A replacement advertises its own task address. Unregister only the
			// expired entry observed before cleanup, never an arbitrary slot.
			current, err := db.First[model.Lease](ctx, s.orm, eq("id", l.Id))
			if err != nil {
				return err
			}
			if current != nil && current.Owner == l.Owner && current.ExpiresAtMs <= time.Now().UnixMilli() {
				if _, err = names.Unregister(ctx, &nspb.UnregisterRequest{Service: ServiceName, NodeId: node, Address: n.Address}); err != nil {
					return err
				}
			}
		}
		// Keep the tombstone until deregistration succeeds. A replacement
		// changes owner, so a retry cannot delete its lease.
		if _, err := s.orm.Delete(ctx, &model.Lease{}, eq("id", l.Id), eq("owner", l.Owner), db.Where{Column: "expires_at_ms", Comparison: db.LessOrEqual, Value: now}); err != nil {
			return err
		}
	}
	return nil
}
