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

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/metrics"
	"github.com/nyan233/airim/infra/rpc"
	"github.com/nyan233/airim/infra/session"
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
	nodeID := os.Getenv("AIRIM_NODE_ID")
	if nodeID == "" {
		nodeID = "mqtt-single"
		if err = os.Setenv("AIRIM_NODE_ID", nodeID); err != nil {
			return err
		}
	}
	orm, err := db.Open(ctx)
	if err != nil {
		return err
	}
	defer orm.Close()
	store := &databaseStore{orm: orm, nodeID: nodeID}
	if err = store.orm.Migrate(ctx, schemaStatements...); err != nil {
		return fmt.Errorf("initialize MQTT database: %w", err)
	}
	if os.Getenv("AIRIM_SESSION_VALKEY_ADDR") != "" {
		cache, cacheErr := session.Open()
		if cacheErr != nil {
			slog.Warn("MQTT device cache unavailable, using database")
		} else {
			store.cache = cache
			defer cache.Close()
		}
	}
	s := newServer(store, nodeID)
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
	listener, err := listenWS(s, address, tlsConfig)
	if err != nil {
		return err
	}
	var closeOnce sync.Once
	var closeErr error
	closeBroker := func() {
		closeOnce.Do(func() {
			s.ready.Store(false)
			closeErr = listener.Close()
		})
	}
	defer closeBroker()
	monitorDone := make(chan struct{})
	go func() {
		defer close(monitorDone)
		tick := time.NewTicker(time.Minute)
		defer tick.Stop()
		for {
			select {
			case <-runCtx.Done():
				return
			case err := <-listener.errors:
				s.mu.Lock()
				s.failLocked(err)
				s.mu.Unlock()
				return
			case <-tick.C:
				poll, cancel := context.WithTimeout(runCtx, 5*time.Second)
				err := store.cleanupNonces(poll)
				cancel()
				if err != nil && runCtx.Err() == nil {
					slog.Warn("MQTT nonce cleanup", "error", err)
				}
			}
		}
	}()
	err = rpc.ServeWithLifecycle(runCtx, ServiceName, &rpcMethods{server: s}, rpc.Lifecycle{
		Ready: func() {
			s.mu.Lock()
			defer s.mu.Unlock()
			if s.fatal == nil && runCtx.Err() == nil {
				s.ready.Store(true)
			}
		},
		BeforeDrain: func() { s.ready.Store(false) },
		Drain:       func(context.Context) error { closeBroker(); return closeErr },
	}, "gateway")
	stop()
	<-monitorDone
	closeBroker()
	s.mu.Lock()
	fatal := s.fatal
	s.mu.Unlock()
	return errors.Join(err, closeErr, fatal)
}
