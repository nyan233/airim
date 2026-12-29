package contact

import (
	"context"
	"os"
	"sync/atomic"
	"time"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/metrics"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	"github.com/nyan233/airim/service/contact/client/model"
	user "github.com/nyan233/airim/service/user/client"
)

type Server struct {
	notifications *mq.Notifications[model.Outbox]
	pushBus       mq.BatchPublisher
	now           func() time.Time
	db            *db.ORM
	users         *user.Client
	mqtt          *mqtt.Client

	applications, approvals, declines, removals atomic.Uint64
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
	bus := mq.NewClient(os.Getenv("AIRIM_MQ_ADDR"))
	s := &Server{pushBus: bus, notifications: mq.NewNotifications(bus, ServiceName, notificationEvent), now: time.Now, mqtt: mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR")), db: orm, users: user.NewClient(os.Getenv("AIRIM_USER_ADDR"))}
	if err := s.migrate(ctx); err != nil {
		return nil, err
	}
	metrics.Register(ctx,
		metrics.Counter("contact_applications_total", "New contact applications committed.", func() float64 { return float64(s.applications.Load()) }),
		metrics.Counter("contact_approvals_total", "Contact applications accepted.", func() float64 { return float64(s.approvals.Load()) }),
		metrics.Counter("contact_declines_total", "Contact applications declined.", func() float64 { return float64(s.declines.Load()) }),
		metrics.Counter("contact_removals_total", "Relationships changed to removed.", func() float64 { return float64(s.removals.Load()) }),
	)
	return s, nil
}

func (s *Server) Close() { _ = s.db.Close() }

func (s *Server) migrate(ctx context.Context) error {
	err := s.db.Migrate(ctx,
		`CREATE TABLE IF NOT EXISTS contact_outbox (id TEXT PRIMARY KEY, user_id INTEGER NOT NULL, peer_id INTEGER NOT NULL, due_at_ms INTEGER NOT NULL)`,
		`CREATE INDEX IF NOT EXISTS contact_outbox_due ON contact_outbox(due_at_ms)`,
		`CREATE TABLE IF NOT EXISTS contact_pairs (
			record_key TEXT PRIMARY KEY, low_id INTEGER NOT NULL, high_id INTEGER NOT NULL,
			requested_by INTEGER NOT NULL, application_version INTEGER NOT NULL, state INTEGER NOT NULL,
			low_remark TEXT NOT NULL, low_label TEXT NOT NULL, high_remark TEXT NOT NULL, high_label TEXT NOT NULL
		)`,
		`CREATE INDEX IF NOT EXISTS contact_low ON contact_pairs(low_id, state, high_id)`,
		`CREATE INDEX IF NOT EXISTS contact_high ON contact_pairs(high_id, state, low_id)`,
		`ALTER TABLE contact_pairs ADD COLUMN IF NOT EXISTS applied_at_ms INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE contact_pairs ADD COLUMN IF NOT EXISTS expires_at_ms INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE contact_pairs ADD COLUMN IF NOT EXISTS accepted_at_ms INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE contact_outbox ADD COLUMN IF NOT EXISTS event_type TEXT NOT NULL DEFAULT ''`,
		`ALTER TABLE contact_outbox ADD COLUMN IF NOT EXISTS application_version INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE contact_outbox ADD COLUMN IF NOT EXISTS accepted_at_ms INTEGER NOT NULL DEFAULT 0`,
		`CREATE TABLE IF NOT EXISTS contact_application_requests (record_key TEXT PRIMARY KEY, contact_id INTEGER NOT NULL, result BLOB NOT NULL)`,
	)
	if err != nil {
		return err
	}
	now := s.now().UnixMilli()
	_, err = s.db.Raw(ctx, `UPDATE contact_pairs SET applied_at_ms = ?, expires_at_ms = ? WHERE state = ? AND applied_at_ms = 0`, now, now+applicationTTL.Milliseconds(), pending)
	return err
}
