package contact

import (
	"context"
	"os"

	db "github.com/nyan233/airim/infra/service/database/client"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	user "github.com/nyan233/airim/service/user/client"
)

type Server struct {
	db    *db.ORM
	users *user.Client
	mqtt  *mqtt.Client
}

func NewFromEnv(ctx context.Context) (*Server, error) {
	s := &Server{mqtt: mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR")), db: db.NewORM(os.Getenv("AIRIM_DATABASE_ADDR")), users: user.NewClient(os.Getenv("AIRIM_USER_ADDR"))}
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
	)
	return s, err
}
