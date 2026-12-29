package admin

import (
	"context"
	"os"
	"regexp"
	"strings"

	db "github.com/nyan233/airim/infra/database"
	"github.com/nyan233/airim/infra/logquery"
	"github.com/nyan233/airim/infra/rpc"
	gateway "github.com/nyan233/airim/infra/service/gateway/client"
	metakv "github.com/nyan233/airim/infra/service/metakv/client"
	mq "github.com/nyan233/airim/infra/service/mq/client"
	mqtt "github.com/nyan233/airim/infra/service/mqtt/client"
	permission "github.com/nyan233/airim/infra/service/permission/client"
	"github.com/nyan233/airim/infra/session"
	"github.com/nyan233/airim/service/admin/client/pb"
	user "github.com/nyan233/airim/service/user/client"
	"github.com/valkey-io/valkey-go"
)

const rootAccount = "root"
const initialPassword = "123456"

type Server struct {
	sessions    valkey.Client
	db          *db.ORM
	users       *user.Client
	gateway     *gateway.Client
	permissions *permission.Client
	mq          *mq.Client
	mqtt        *mqtt.Client
	configs     *metakv.Client
	logs        *logquery.Client
	registry    []rpc.Service
}

func NewFromEnv(ctx context.Context) (_ *Server, err error) {
	registry, err := rpc.LoadServices()
	if err != nil {
		return nil, err
	}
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
		db:          orm,
		users:       user.NewClient(os.Getenv("AIRIM_USER_ADDR")),
		permissions: permission.NewClient(os.Getenv("AIRIM_PERMISSION_ADDR")), registry: registry,
		mq: mq.NewClient(os.Getenv("AIRIM_MQ_ADDR")), mqtt: mqtt.NewClient(os.Getenv("AIRIM_MQTT_ADDR")),
		configs: metakv.NewClient(os.Getenv("AIRIM_METAKV_ADDR")),
		gateway: gateway.NewClient(""),
	}
	if endpoint := os.Getenv("AIRIM_VICTORIALOGS_URL"); endpoint != "" {
		s.logs, err = logquery.NewClient(endpoint)
		if err != nil {
			return nil, err
		}
	}
	if err := s.db.Migrate(ctx,
		`CREATE TABLE IF NOT EXISTS admin_accounts (
			id INTEGER PRIMARY KEY AUTO_INCREMENT, account TEXT NOT NULL, password_hash TEXT NOT NULL,
			must_change_password BOOLEAN NOT NULL, disabled BOOLEAN NOT NULL, auth_version INTEGER NOT NULL
		)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS admin_account_name ON admin_accounts(account)`,
		`CREATE TABLE IF NOT EXISTS admin_sessions (
			token_hash TEXT PRIMARY KEY, account_id INTEGER NOT NULL, expires_at INTEGER NOT NULL, account_version INTEGER NOT NULL
		)`,
		`CREATE INDEX IF NOT EXISTS admin_sessions_account ON admin_sessions(account_id, expires_at)`,
		`CREATE TABLE IF NOT EXISTS admin_push_tests (
			id INTEGER PRIMARY KEY AUTO_INCREMENT, admin_id INTEGER NOT NULL, request_id TEXT NOT NULL,
			test_id TEXT NOT NULL, user_id INTEGER NOT NULL, device_id TEXT NOT NULL, reason TEXT NOT NULL,
			created_at_ms INTEGER NOT NULL, expires_at_ms INTEGER NOT NULL, operator_window INTEGER NOT NULL,
			device_window INTEGER NOT NULL, result BLOB NOT NULL
		)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS admin_push_request ON admin_push_tests(admin_id, request_id)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS admin_push_operator_limit ON admin_push_tests(admin_id, operator_window)`,
		`CREATE UNIQUE INDEX IF NOT EXISTS admin_push_device_limit ON admin_push_tests(device_id, device_window)`,
	); err != nil {
		return nil, err
	}
	if err := s.bootstrap(ctx); err != nil {
		return nil, err
	}
	s.sessions, err = session.Open()
	if err != nil {
		return nil, err
	}
	return s, nil
}

func (s *Server) Close() {
	s.sessions.Close()
	_ = s.db.Close()
}

func eq(column string, value any) db.Where {
	return db.Where{Column: column, Comparison: db.Equal, Value: value}
}

var accountPattern = regexp.MustCompile("^[a-z0-9_]{3,32}$")

func accountName(raw string) string {
	return strings.ToLower(strings.TrimSpace(raw))
}

func validReason(reason string) bool {
	return len(reason) <= 512 && strings.TrimSpace(reason) != ""
}

func pageLimit(input uint32, after int64) (uint32, error) {
	if input > 100 || after < 0 {
		return 0, reject(pb.ErrorCode_ADMIN_INVALID_ARGUMENT, "invalid cursor or limit")
	}
	if input == 0 {
		return 25, nil
	}
	return input, nil
}
