package main

import (
	"context"
	"crypto/tls"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"os"
	"strconv"
	"sync"
	"time"

	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	db "github.com/nyan233/airim/infra/service/database/client"
	mqclient "github.com/nyan233/airim/infra/service/mq/client"
	mqpb "github.com/nyan233/airim/infra/service/mq/client/pb"
	mqttclient "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/infra/service/mqtt/client/pb"
	"google.golang.org/protobuf/proto"
)

func main() { rpc.Main(ServiceName, run) }

func mqttTLS() (*tls.Config, error) {
	certPath, keyPath := os.Getenv("AIRIM_MQTT_TLS_CERT_FILE"), os.Getenv("AIRIM_MQTT_TLS_KEY_FILE")
	if certPath == "" && keyPath == "" {
		return nil, nil
	}
	if certPath == "" || keyPath == "" {
		return nil, errors.New("both MQTT TLS certificate and key files are required")
	}
	cert, err := tls.LoadX509KeyPair(certPath, keyPath)
	if err != nil {
		return nil, err
	}
	return &tls.Config{MinVersion: tls.VersionTLS12, Certificates: []tls.Certificate{cert}}, nil
}

func run(ctx context.Context) error {
	port, err := rpc.Port(ServiceName, "mqtt_ws")
	if err != nil {
		return err
	}
	tlsConfig, err := mqttTLS()
	if err != nil {
		return err
	}
	address := net.JoinHostPort(os.Getenv("AIRIM_BIND_HOST"), strconv.Itoa(port))
	boundListener, err := net.Listen("tcp", address)
	if err != nil {
		return err
	}
	defer boundListener.Close()
	nodeID := os.Getenv("AIRIM_NODE_ID")
	if nodeID == "" {
		nodeID = "mqtt-single"
		if err = os.Setenv("AIRIM_NODE_ID", nodeID); err != nil {
			return err
		}
	}
	mq := mqclient.NewClient("")
	bootstrap, cancel := context.WithTimeout(ctx, 10*time.Second)
	err = ensurePresenceTopic(bootstrap, mq)
	cancel()
	if err != nil {
		return fmt.Errorf("initialize MQTT presence topic: %w", err)
	}
	store := &databaseStore{orm: db.NewORM(""), nodeID: nodeID}
	if err = store.initialize(ctx); err != nil {
		return fmt.Errorf("initialize MQTT database: %w", err)
	}
	if err = store.reconcile(ctx, nodeID, pb.PresenceReason_NODE_RESTART); err != nil {
		return err
	}
	s, err := newServer(store, nodeID)
	if err != nil {
		return err
	}
	metrics.Register(ctx,
		metrics.Gauge("mqtt_ready", "Whether this node accepts device connections.", func() float64 { return metrics.Bool(s.ready.Load()) }),
		metrics.Gauge("mqtt_online_devices", "Active local device connections.", func() float64 {
			s.mu.Lock()
			defer s.mu.Unlock()
			return float64(len(s.active))
		}),
		metrics.Counter("mqtt_auth_rejections_total", "MQTT CONNECT authentication rejections.", func() float64 { return float64(s.authRejected.Load()) }),
		metrics.Counter("mqtt_notifications_dropped_total", "Notifications dropped by the broker.", func() float64 { return float64(s.dropped.Load()) }),
	)
	runCtx, stop := context.WithCancel(ctx)
	defer stop()
	s.stop = stop
	listener := &wsListener{s: s, address: address, netListener: boundListener, tls: tlsConfig, errors: make(chan error, 1)}
	if err = s.broker.AddListener(listener); err != nil {
		return err
	}
	if err = s.broker.Serve(); err != nil {
		listener.Close(func(string) {})
		return err
	}
	var closeOnce sync.Once
	var closeErr error
	closeBroker := func() {
		closeOnce.Do(func() {
			s.ready.Store(false)
			closeErr = s.broker.Close()
			s.mu.Lock()
			fatal := s.fatal
			s.mu.Unlock()
			if fatal == nil {
				cleanup, cancel := context.WithTimeout(context.Background(), 15*time.Second)
				closeErr = errors.Join(closeErr, store.reconcile(cleanup, nodeID, pb.PresenceReason_SERVER_SHUTDOWN))
				cancel()
			}
		})
	}
	defer closeBroker()
	workers := s.startOutbox(runCtx, mq)
	monitorDone := make(chan struct{})
	go func() {
		defer close(monitorDone)
		select {
		case <-runCtx.Done():
		case err := <-listener.errors:
			s.mu.Lock()
			s.failLocked(err)
			s.mu.Unlock()
		}
	}()
	err = rpc.ServeWithLifecycle(runCtx, ServiceName, &rpcMethods{server: s}, rpc.Lifecycle{
		Registered: func() {
			s.mu.Lock()
			defer s.mu.Unlock()
			if s.fatal == nil && runCtx.Err() == nil {
				s.ready.Store(true)
			}
		},
		BeforeUnregister: func() { s.ready.Store(false) },
		AfterUnregister:  func(context.Context) error { closeBroker(); return closeErr },
	}, "gateway")
	stop()
	<-workers
	<-monitorDone
	closeBroker()
	s.mu.Lock()
	fatal := s.fatal
	s.mu.Unlock()
	if fatal == nil && closeErr == nil {
		flush, cancel := context.WithTimeout(context.Background(), leaseTTL+3*time.Second)
		if flushErr := flushOutbox(flush, store, mq); flushErr != nil {
			slog.Warn("mqtt shutdown leaves durable presence outbox for restart", "error", flushErr)
		}
		cancel()
	}
	cleanup, finish := context.WithTimeout(context.Background(), 3*time.Second)
	defer finish()
	if releaseErr := store.release(cleanup); releaseErr != nil {
		slog.Warn("mqtt lease release", "error", releaseErr)
	}
	return errors.Join(err, closeErr, fatal)
}

// The last broker may be shutting down just after a peer died between
// claiming a shard and acknowledging MQ. Flush free shards first, then give
// that claim one lease period to finish or expire before leaving durable work.
func flushOutbox(ctx context.Context, store *databaseStore, mq *mqclient.Client) error {
	for {
		busy, err := flushAvailable(ctx, store, mq)
		if err != nil || !busy {
			return err
		}
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(heartbeat / 2):
		}
		if err := store.renew(ctx); err != nil {
			return err
		}
	}
}

func flushAvailable(ctx context.Context, store *databaseStore, mq *mqclient.Client) (bool, error) {
	busy := false
	for shard := uint32(0); shard < mqttclient.PresencePartitions; shard++ {
		for {
			row, err := store.pending(ctx, shard)
			if errors.Is(err, errPublisherBusy) {
				busy = true
				break
			}
			if err != nil {
				return false, err
			}
			if row == nil {
				break
			}
			msg := new(mqpb.Message)
			if err = proto.Unmarshal(row.Message, msg); err != nil {
				return false, err
			}
			publishCtx, err := mqclient.RestoreMessageContext(ctx, msg)
			if err != nil {
				return false, err
			}
			if _, err = mq.Publish(publishCtx, &mqpb.PublishRequest{Message: msg}); err != nil {
				return false, err
			}
			if err = store.acknowledge(ctx, row); err != nil {
				return false, err
			}
		}
	}
	return busy, nil
}
